from django.conf import settings
from django.db import models

from apps.patients.models import Patient
from apps.risk.models import RiskResult


class Alert(models.Model):

    class ReceiverRole(models.TextChoices):
        DOCTOR = "doctor", "Doctor"
        CHW = "chw", "Community Health Worker"
        ADMIN = "admin", "Admin"

    class Status(models.TextChoices):
        UNREAD = "unread", "Unread"
        READ = "read", "Read"

    patient = models.ForeignKey(
        Patient,
        on_delete=models.CASCADE,
        related_name="alerts",
    )

    risk_result = models.ForeignKey(
        RiskResult,
        on_delete=models.CASCADE,
        related_name="alerts",
    )

    receiver_role = models.CharField(
        max_length=20,
        choices=ReceiverRole.choices,
    )

    receiver = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="received_alerts",
    )

    alert_type = models.CharField(
        max_length=100,
        blank=True,
        null=True,
    )

    message = models.TextField(
        blank=True,
        null=True,
    )

    status = models.CharField(
        max_length=10,
        choices=Status.choices,
        default=Status.UNREAD,
    )

    created_at = models.DateTimeField(
        auto_now_add=True
    )

    class Meta:
        db_table = "alerts"
        ordering = ["-created_at"]

    def __str__(self):
        return (
            f"Alert #{self.id} - "
            f"{self.receiver_role} - "
            f"{self.patient.name}"
        )