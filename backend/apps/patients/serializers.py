from rest_framework import serializers
from .models import Patient


class PatientSerializer(serializers.ModelSerializer):
    created_by_name = serializers.CharField(source="created_by.name", read_only=True)
    assigned_chw_name = serializers.CharField(
        source="assigned_chw.name", read_only=True, allow_null=True
    )

    class Meta:
        model = Patient
        fields = [
            "id", "user", "name", "age", "gender", "phone", "village",
            "union_name", "upazila", "district", "pregnancy_status",
            "emergency_contact", "created_by", "created_by_name",
            "assigned_chw", "assigned_chw_name", "created_at",
        ]
        read_only_fields = [
            "user", "created_by", "created_by_name", "assigned_chw",
            "assigned_chw_name", "created_at",
        ]

    def validate_age(self, value):
        if value <= 0:
            raise serializers.ValidationError("Age must be greater than 0.")
        return value

    def validate(self, attrs):
        gender = attrs.get("gender", getattr(self.instance, "gender", None))
        pregnancy_status = attrs.get(
            "pregnancy_status", getattr(self.instance, "pregnancy_status", "no")
        )
        if pregnancy_status == "yes" and gender != "female":
            raise serializers.ValidationError({
                "pregnancy_status": "Pregnancy status can be Yes only for female patients."
            })
        return attrs


class PatientSelfProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = Patient
        fields = [
            "id", "name", "age", "gender", "phone", "village",
            "union_name", "upazila", "district", "pregnancy_status",
            "emergency_contact",
        ]
        read_only_fields = ["id"]

    def validate_age(self, value):
        if value <= 0:
            raise serializers.ValidationError("Age must be greater than 0.")
        return value

    def validate(self, attrs):
        gender = attrs.get("gender", getattr(self.instance, "gender", None))
        pregnancy_status = attrs.get(
            "pregnancy_status", getattr(self.instance, "pregnancy_status", "no")
        )
        if pregnancy_status == "yes" and gender != "female":
            raise serializers.ValidationError({
                "pregnancy_status": "Pregnancy status can be Yes only for a female patient."
            })
        return attrs
