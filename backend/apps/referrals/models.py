from django.conf import settings
from django.db import models

from apps.patients.models import Patient
from apps.risk.models import RiskResult


class Referral(models.Model):

    class ReferralType(models.TextChoices):
        CHW_FOLLOWUP = "CHW Follow-up", "CHW Follow-up"
        DOCTOR_CONSULTATION = "Doctor Consultation", "Doctor Consultation"
        EMERGENCY_REFERRAL = "Emergency Referral", "Emergency Referral"

    class Status(models.TextChoices):
        PENDING = "pending", "Pending"
        REVIEWED = "reviewed", "Reviewed"
        COMPLETED = "completed", "Completed"

    patient = models.ForeignKey(
        Patient,
        on_delete=models.CASCADE,
        related_name="referrals",
    )

    risk_result = models.ForeignKey(
        RiskResult,
        on_delete=models.CASCADE,
        related_name="referrals",
    )

    doctor = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="doctor_referrals",
    )

    chw = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="chw_referrals",
    )

    referral_type = models.CharField(
        max_length=30,
        choices=ReferralType.choices,
    )

    reason = models.TextField(
        blank=True,
        null=True,
    )

    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.PENDING,
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    reviewed_at = models.DateTimeField(
        blank=True,
        null=True,
    )

    class Meta:
        db_table = "referrals"
        ordering = ["-created_at"]

    def __str__(self):
        return (
            f"Referral #{self.id} - "
            f"{self.patient.name} - "
            f"{self.referral_type}"
        )