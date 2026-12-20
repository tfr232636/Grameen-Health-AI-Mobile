from math import isfinite

from rest_framework import serializers

from .models import SymptomRecord


class GeneralTriageSerializer(serializers.ModelSerializer):

    class Meta:
        model = SymptomRecord

        fields = [
            "id",
            "patient",
            "symptoms_text",
            "fever",
            "cough",
            "breathing_problem",
            "chest_pain",
            "diarrhea",
            "vomiting",
            "headache",
            "weakness",
            "duration_days",
            "temperature",
            "comorbidity",
            "created_at",
        ]

        extra_kwargs = {
            "fever": {"required": True},
            "cough": {"required": True},
            "breathing_problem": {"required": True},
            "chest_pain": {"required": True},
            "diarrhea": {"required": True},
            "vomiting": {"required": True},
            "headache": {"required": True},
            "weakness": {"required": True},
            "duration_days": {"required": True},
            "temperature": {
                "required": True,
                "allow_null": True,
            },
        }

        read_only_fields = [
            "id",
            "created_at",
        ]

    def validate_temperature(self, value):

        if value is None:
            return None

        if not isfinite(value):
            raise serializers.ValidationError(
                "Temperature must be a finite number or null."
            )

        return value

    def validate_duration_days(self, value):
        if value < 0:
            raise serializers.ValidationError(
                "Duration cannot be negative."
            )

        return value