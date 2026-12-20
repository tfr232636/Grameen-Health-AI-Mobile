import hashlib

from django.conf import settings
from django.db import models

from apps.referrals.models import Referral


class DoctorNote(models.Model):

    referral = models.ForeignKey(
        Referral,
        on_delete=models.CASCADE,
        related_name="doctor_notes",
    )

    doctor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="doctor_notes",
    )

    note = models.TextField()

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        db_table = "doctor_notes"
        ordering = ["-created_at"]

    def __str__(self):
        return (
            f"Doctor Note #{self.id} - "
            f"Referral #{self.referral_id}"
        )


class DoctorNoteTranslation(models.Model):
    """One reviewed Bangla translation per original doctor note."""

    class TranslationStatus(models.TextChoices):
        DRAFT = "draft", "Draft"
        APPROVED = "approved", "Approved"
        REJECTED = "rejected", "Rejected"

    class TranslationSource(models.TextChoices):
        MANUAL = "manual", "Manual"
        AI_DRAFT = "ai_draft", "AI Draft"

    doctor_note = models.ForeignKey(
        DoctorNote,
        on_delete=models.CASCADE,
        related_name="translations",
    )
    language = models.CharField(
        max_length=10,
        choices=[("bn", "Bangla")],
        default="bn",
    )
    translated_text = models.TextField()
    source_note_sha256 = models.CharField(max_length=64)
    approved_text_sha256 = models.CharField(
        max_length=64,
        blank=True,
        default="",
    )
    translation_source = models.CharField(
        max_length=20,
        choices=TranslationSource.choices,
        default=TranslationSource.MANUAL,
    )
    status = models.CharField(
        max_length=20,
        choices=TranslationStatus.choices,
        default=TranslationStatus.DRAFT,
    )
    approved_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="approved_doctor_note_translations",
    )
    approved_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["doctor_note", "language"],
                name="unique_doctor_note_language",
            ),
        ]
        ordering = ["-updated_at"]

    @property
    def is_current_approved(self):
        """Verify status, approver, original note AND approved translated bytes."""
        if self.status != self.TranslationStatus.APPROVED:
            return False
        if not self.approved_by_id or not self.approved_at:
            return False
        if self.approved_by_id != self.doctor_note.doctor_id:
            return False
        if not self.translated_text.strip():
            return False
        if not self.source_note_sha256 or not self.approved_text_sha256:
            return False
        original_hash = hashlib.sha256(
            (self.doctor_note.note or "").encode("utf-8")
        ).hexdigest()
        translation_hash = hashlib.sha256(
            self.translated_text.encode("utf-8")
        ).hexdigest()
        return (
            original_hash == self.source_note_sha256
            and translation_hash == self.approved_text_sha256
        )

    def __str__(self):
        return (
            f"Doctor Note #{self.doctor_note_id} "
            f"- {self.language} - {self.status}"
        )
