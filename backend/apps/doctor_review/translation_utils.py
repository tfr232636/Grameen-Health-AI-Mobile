"""Read-only helper: never expose unapproved or modified medical translations."""


def approved_bangla_note(note):
    """Return an approved, hash-current Bangla translation or None.

    Works with prefetch_related('translations') to avoid per-note DB queries.
    """
    for translation in note.translations.all():
        if translation.language == "bn" and translation.is_current_approved:
            return translation.translated_text
    return None
