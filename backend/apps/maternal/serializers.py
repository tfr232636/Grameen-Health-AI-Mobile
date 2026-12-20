from math import isfinite

from rest_framework import serializers

from .models import MaternalRecord


class MaternalRecordSerializer(serializers.ModelSerializer):

    patient_name = serializers.CharField(
        source="patient.name",
        read_only=True,
    )

    patient_age = serializers.IntegerField(
        source="patient.age",
        read_only=True,
    )

    class Meta:
        model = MaternalRecord

        fields = [
            "id",
            "patient",
            "patient_name",
            "patient_age",
            "pregnancy_week",
            "systolic_bp",
            "diastolic_bp",
            "hemoglobin",
            "blood_sugar",
            "body_temperature",
            "heart_rate",
            "bleeding",
            "swelling",
            "severe_headache",
            "reduced_fetal_movement",
            "previous_miscarriage",
            "previous_c_section",
            "previous_complication",
            "anc_visit_count",
            "created_at",
        ]

        read_only_fields = [
            "id",
            "patient_name",
            "patient_age",
            "created_at",
        ]

        extra_kwargs = {
            "patient": {
                "required": True,
            },
            "pregnancy_week": {
                "required": True,
            },
            "systolic_bp": {
                "required": True,
                "allow_null": False,
            },
            "diastolic_bp": {
                "required": True,
                "allow_null": False,
            },
            "hemoglobin": {
                "required": True,
                "allow_null": False,
            },
            "bleeding": {
                "required": True,
            },
            "swelling": {
                "required": True,
            },
            "severe_headache": {
                "required": True,
            },
            "reduced_fetal_movement": {
                "required": True,
            },
            "previous_miscarriage": {
                "required": True,
            },
            "previous_c_section": {
                "required": True,
            },
            "previous_complication": {
                "required": True,
            },
            "anc_visit_count": {
                "required": True,
            },
        }

    def validate_pregnancy_week(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Pregnancy week must be greater than 0."
            )

        return value

    def validate_systolic_bp(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Systolic BP must be greater than 0."
            )

        return value

    def validate_diastolic_bp(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Diastolic BP must be greater than 0."
            )

        return value

    def validate_hemoglobin(self, value):
        if value <= 0:
            raise serializers.ValidationError(
                "Hemoglobin must be greater than 0."
            )

        return value

    def validate_anc_visit_count(self, value):
        if value < 0:
            raise serializers.ValidationError(
                "ANC visit count cannot be negative."
            )

        return value

    def validate(self, attrs):
        for field in [
            "hemoglobin",
            "blood_sugar",
            "body_temperature",
            "heart_rate",
        ]:
            value = attrs.get(field)

            if value is not None:
                if not isfinite(value) or value <= 0:
                    raise serializers.ValidationError({
                        field: "Enter a finite positive number."
                    })

        patient = attrs.get("patient")

        if (
            patient
            and patient.pregnancy_status != "yes"
        ):
            raise serializers.ValidationError({
                "patient":
                    "Maternal record can only be submitted "
                    "for a patient whose pregnancy status is Yes."
            })

        return attrs