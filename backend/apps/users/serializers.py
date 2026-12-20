from django.contrib.auth import get_user_model
from django.db import transaction
from .models import DoctorProfile
from rest_framework import serializers
from rest_framework_simplejwt.serializers import (
    TokenObtainPairSerializer,
)

User = get_user_model()


# ============================================================
# USER SERIALIZER
# ============================================================

class UserSerializer(serializers.ModelSerializer):

    class Meta:
        model = User

        fields = [
            "id",
            "name",
            "email",
            "phone",
            "role",
            "status",
        ]

        read_only_fields = fields


# ============================================================
# PUBLIC REGISTRATION
# ============================================================

class RegisterSerializer(serializers.ModelSerializer):

    password = serializers.CharField(
        write_only=True,
        min_length=8,
    )

    bmdc_registration_number = serializers.CharField(
        write_only=True,
        required=False,
        max_length=50,
    )

    specialization = serializers.CharField(
        write_only=True,
        required=False,
        max_length=120,
    )

    class Meta:
        model = User

        fields = [
            "id",
            "name",
            "email",
            "phone",
            "role",
            "password",
            "bmdc_registration_number",
            "specialization",
        ]

        read_only_fields = ["id"]

    def validate_role(self, value):

        allowed_roles = [
            "patient",
            "chw",
            "doctor",
        ]

        if value not in allowed_roles:
            raise serializers.ValidationError(
                "Public registration is available only "
                "for Patient, CHW and Doctor accounts."
            )

        return value

    def validate(self, attrs):

        role = attrs.get("role")

        bmdc = attrs.get(
            "bmdc_registration_number"
        )

        specialization = attrs.get(
            "specialization"
        )

        if role == "doctor":

            errors = {}

            if not bmdc:
                errors["bmdc_registration_number"] = (
                    "BMDC registration number is required."
                )

            if not specialization:
                errors["specialization"] = (
                    "Doctor specialization is required."
                )

            if bmdc and DoctorProfile.objects.filter(
                bmdc_registration_number=bmdc
            ).exists():
                errors["bmdc_registration_number"] = (
                    "This BMDC registration number "
                    "is already registered."
                )

            if errors:
                raise serializers.ValidationError(errors)

        else:

            if bmdc or specialization:
                raise serializers.ValidationError(
                    "Doctor credentials are only "
                    "accepted for Doctor registration."
                )

        return attrs

    @transaction.atomic
    def create(self, validated_data):

        password = validated_data.pop("password")

        bmdc = validated_data.pop(
            "bmdc_registration_number",
            None,
        )

        specialization = validated_data.pop(
            "specialization",
            None,
        )

        role = validated_data["role"]

        # CHW and Doctor accounts require approval.
        requires_approval = role in [
            "chw",
            "doctor",
        ]

        account_status = (
            "inactive"
            if requires_approval
            else "active"
        )

        user = User.objects.create_user(
            password=password,
            status=account_status,
            is_active=not requires_approval,
            **validated_data,
        )

        if role == "doctor":

            DoctorProfile.objects.create(
                user=user,
                bmdc_registration_number=bmdc,
                specialization=specialization,
                verification_status="pending",
            )

        return user


# ============================================================
# JWT LOGIN
# ============================================================

class CustomTokenObtainPairSerializer(
    TokenObtainPairSerializer
):

    @classmethod
    def get_token(cls, user):

        token = super().get_token(user)

        token["name"] = user.name
        token["email"] = user.email
        token["role"] = user.role

        return token

    def validate(self, attrs):

        data = super().validate(attrs)

        if (
            not self.user.is_active
            or self.user.status != "active"
        ):
            raise serializers.ValidationError(
                "This account is inactive "
                "or awaiting administrator approval."
            )

        data["user"] = UserSerializer(
            self.user
        ).data

        return data


# ============================================================
# ADMIN ACCOUNT STATUS UPDATE
# ============================================================

class AdminUserStatusSerializer(
    serializers.Serializer
):
    status = serializers.ChoiceField(
        choices=[
            "active",
            "inactive",
        ]
    )

# ============================================================
# ADMIN CREATES DOCTOR ACCOUNT
# ============================================================

class AdminDoctorCreateSerializer(RegisterSerializer):

    # The role is always doctor.
    # Clients cannot choose another role.
    role = serializers.HiddenField(
        default="doctor"
    )

    def create(self, validated_data):

        # Enforce doctor role at the server side.
        validated_data["role"] = "doctor"

        return super().create(validated_data)