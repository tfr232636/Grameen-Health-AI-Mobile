from django.conf import settings
from django.db import models


class Patient(models.Model):

    class Gender(models.TextChoices):
        MALE = "male", "Male"
        FEMALE = "female", "Female"
        OTHER = "other", "Other"

    class PregnancyStatus(models.TextChoices):
        YES = "yes", "Yes"
        NO = "no", "No"

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="patient_profiles",
    )

    name = models.CharField(max_length=100)

    age = models.IntegerField()

    gender = models.CharField(
        max_length=10,
        choices=Gender.choices,
    )

    phone = models.CharField(
        max_length=30,
        blank=True,
        null=True,
    )

    village = models.CharField(
        max_length=100,
        blank=True,
        null=True,
    )

    union_name = models.CharField(
        max_length=100,
        blank=True,
        null=True,
    )

    upazila = models.CharField(
        max_length=100,
        blank=True,
        null=True,
    )

    district = models.CharField(
        max_length=100,
        blank=True,
        null=True,
    )

    pregnancy_status = models.CharField(
        max_length=3,
        choices=PregnancyStatus.choices,
        default=PregnancyStatus.NO,
    )

    emergency_contact = models.CharField(
        max_length=30,
        blank=True,
        null=True,
    )

    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="created_patients",
    )

    assigned_chw = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="assigned_patients",
        limit_choices_to={"role": "chw"},
        help_text="CHW assigned to manage this patient.",
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["user"],
                name="unique_patient_linked_user",
            ),
        ]

        db_table = "patients"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.name} - {self.id}"