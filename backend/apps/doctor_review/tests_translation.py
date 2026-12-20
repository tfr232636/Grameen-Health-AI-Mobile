"""Unit tests for preserving the original note and translation integrity."""

import hashlib
from datetime import datetime, timezone

from django.test import SimpleTestCase

from .models import DoctorNote, DoctorNoteTranslation


def digest(s):
    return hashlib.sha256(s.encode("utf-8")).hexdigest()


class DoctorNoteTranslationIntegrityTests(SimpleTestCase):
    def make_translation(self):
        note = DoctorNote(note="Visit hospital within 24 hours.")
        text = "২৪ ঘণ্টার মধ্যে হাসপাতালে যান।"
        translation = DoctorNoteTranslation(
            doctor_note=note,
            translated_text=text,
            source_note_sha256=digest(note.note),
            approved_text_sha256=digest(text),
            status=DoctorNoteTranslation.TranslationStatus.APPROVED,
            approved_at=datetime.now(timezone.utc),
        )
        translation.approved_by_id = 1
        return note, translation

    def test_valid_hashes_accept_approved_translation(self):
        note, translation = self.make_translation()
        self.assertTrue(translation.is_current_approved)

    def test_original_note_changed_invalidates_approval(self):
        note, translation = self.make_translation()
        note.note = "Different doctor's instructions."
        self.assertFalse(translation.is_current_approved)

    def test_bangla_text_changed_invalidates_approval(self):
        note, translation = self.make_translation()
        translation.translated_text += " Extra"
        self.assertFalse(translation.is_current_approved)

    def test_draft_never_appears_as_approved(self):
        _, translation = self.make_translation()
        translation.status = DoctorNoteTranslation.TranslationStatus.DRAFT
        self.assertFalse(translation.is_current_approved)
