from django.db import models

from apps.patients.models import Patient


class MaternalRecord(models.Model):

    class YesNo(models.TextChoices):
        YES = "yes", "Yes"
        NO = "no", "No"

    patient = models.ForeignKey(
        Patient,
        on_delete=models.CASCADE,
        related_name="maternal_records",
    )

    pregnancy_week = models.IntegerField()

    systolic_bp = models.IntegerField(
        null=True,
        blank=True,
    )

    diastolic_bp = models.IntegerField(
        null=True,
        blank=True,
    )

    hemoglobin = models.FloatField(
        null=True,
        blank=True,
    )

    blood_sugar = models.FloatField(
        null=True,
        blank=True,
    )

    body_temperature = models.FloatField(
        null=True,
        blank=True,
    )

    heart_rate = models.IntegerField(
        null=True,
        blank=True,
    )

    bleeding = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    swelling = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    severe_headache = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    reduced_fetal_movement = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    previous_miscarriage = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    previous_c_section = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    previous_complication = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    anc_visit_count = models.IntegerField(
        default=0
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        db_table = "maternal_records"
        ordering = ["-created_at"]

    def __str__(self):
        return (
            f"Maternal Record #{self.id} - "
            f"{self.patient.name}"
        )