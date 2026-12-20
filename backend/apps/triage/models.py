from django.db import models

from apps.patients.models import Patient


class SymptomRecord(models.Model):

    class YesNo(models.TextChoices):
        YES = "yes", "Yes"
        NO = "no", "No"

    patient = models.ForeignKey(
        Patient,
        on_delete=models.CASCADE,
        related_name="symptom_records",
    )

    symptoms_text = models.TextField(
        blank=True,
        null=True,
    )

    fever = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    cough = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    breathing_problem = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    chest_pain = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    diarrhea = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    vomiting = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    headache = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    weakness = models.CharField(
        max_length=3,
        choices=YesNo.choices,
        default=YesNo.NO,
    )

    duration_days = models.IntegerField(
        default=0
    )

    temperature = models.FloatField(
        blank=True,
        null=True,
    )

    comorbidity = models.CharField(
        max_length=150,
        blank=True,
        null=True,
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        db_table = "symptom_records"
        ordering = ["-created_at"]

    def _str_(self):
        return f"Symptom Record #{self.id} - {self.patient.name}"