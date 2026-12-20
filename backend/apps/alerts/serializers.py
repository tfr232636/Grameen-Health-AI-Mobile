from rest_framework import serializers

from apps.alerts.models import Alert
from apps.risk.models import RiskResult


class CHWAlertSerializer(serializers.ModelSerializer):
    patient_name = serializers.CharField(
        source="patient.name",
        read_only=True,
    )

    risk_level = serializers.CharField(
        source="risk_result.risk_level",
        read_only=True,
    )

    case_type = serializers.CharField(
        source="risk_result.case_type",
        read_only=True,
    )

    recommendation = serializers.CharField(
        source="risk_result.recommendation",
        read_only=True,
    )

    class Meta:
        model = Alert

        fields = [
            "id",
            "patient",
            "patient_name",
            "risk_result",
            "case_type",
            "risk_level",
            "receiver_role",
            "alert_type",
            "message",
            "recommendation",
            "status",
            "created_at",
        ]


class CHWHighRiskCaseSerializer(serializers.ModelSerializer):
    patient_name = serializers.CharField(
        source="patient.name",
        read_only=True,
    )

    patient_age = serializers.IntegerField(
        source="patient.age",
        read_only=True,
    )

    pregnancy_status = serializers.CharField(
        source="patient.pregnancy_status",
        read_only=True,
    )

    class Meta:
        model = RiskResult

        fields = [
            "id",
            "patient",
            "patient_name",
            "patient_age",
            "pregnancy_status",
            "case_type",
            "risk_score",
            "risk_level",
            "main_reasons",
            "recommendation",
            "created_at",
        ]