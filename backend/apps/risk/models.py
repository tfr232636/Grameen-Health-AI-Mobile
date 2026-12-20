from django.db import models

from apps.patients.models import Patient


class RiskResult(models.Model):

    class CaseType(models.TextChoices):
        GENERAL = "general", "General"
        MATERNAL = "maternal", "Maternal"

    class RiskLevel(models.TextChoices):
        LOW = "Low Risk", "Low Risk"
        MODERATE = "Moderate Risk", "Moderate Risk"
        HIGH = "High Risk", "High Risk"
        EMERGENCY = "Emergency", "Emergency"

    patient = models.ForeignKey(
        Patient,
        on_delete=models.CASCADE,
        related_name="risk_results",
    )

    case_type = models.CharField(
        max_length=20,
        choices=CaseType.choices,
    )

    source_record_id = models.IntegerField(
        blank=True,
        null=True,
    )

    risk_score = models.IntegerField(
        default=0
    )

    risk_level = models.CharField(
        max_length=20,
        choices=RiskLevel.choices,
    )

    main_reasons = models.TextField(
        blank=True,
        null=True,
    )

    recommendation = models.TextField(
        blank=True,
        null=True,
    )

    model_name = models.CharField(
        max_length=100,
        default="Rule-Based MVP Engine",
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        db_table = "risk_results"
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.patient.name} - {self.risk_level}"