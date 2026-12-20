from rest_framework import serializers

from apps.referrals.models import Referral

from .models import DoctorNote
from .translation_utils import approved_bangla_note


class DoctorReferralSerializer(serializers.ModelSerializer):
    patient_name = serializers.CharField(
        source="patient.name",
        read_only=True,
    )

    patient_age = serializers.IntegerField(
        source="patient.age",
        read_only=True,
    )

    case_type = serializers.CharField(
        source="risk_result.case_type",
        read_only=True,
    )

    risk_score = serializers.IntegerField(
        source="risk_result.risk_score",
        read_only=True,
    )

    risk_level = serializers.CharField(
        source="risk_result.risk_level",
        read_only=True,
    )

    main_reasons = serializers.CharField(
        source="risk_result.main_reasons",
        read_only=True,
    )

    recommendation = serializers.CharField(
        source="risk_result.recommendation",
        read_only=True,
    )

    class Meta:
        model = Referral

        fields = [
            "id",
            "patient",
            "patient_name",
            "patient_age",
            "case_type",
            "risk_score",
            "risk_level",
            "main_reasons",
            "recommendation",
            "referral_type",
            "reason",
            "status",
            "created_at",
        ]
        


class DoctorNoteSerializer(serializers.ModelSerializer):

    doctor_name = serializers.CharField(
        source="doctor.name",
        read_only=True,
    )
    # Only approved and hash-verified translation is sent.
    note_bn = serializers.SerializerMethodField()

    def get_note_bn(self, obj):
        return approved_bangla_note(obj)

    class Meta:
        model = DoctorNote

        fields = [
            "id",
            "doctor",
            "doctor_name",
            "note",
            "note_bn",
            "created_at",
        ]

        read_only_fields = [
            "id",
            "doctor",
            "doctor_name",
            "note_bn",
            "created_at",
        ]


class DoctorNoteTranslationDraftSerializer(serializers.Serializer):
    translated_text = serializers.CharField(
        max_length=6000,
        allow_blank=False,
        trim_whitespace=True,
    )

    def validate_translated_text(self, value):
        if not value.strip():
            raise serializers.ValidationError("Bangla translation is required.")
        return value
