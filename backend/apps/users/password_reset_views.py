import logging
import secrets
from datetime import timedelta

from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.mail import send_mail
from django.db import transaction
from django.utils import timezone
from django.utils.crypto import salted_hmac

from rest_framework import serializers, status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.throttling import SimpleRateThrottle
from rest_framework.views import APIView

from .models import PasswordResetOTP


User = get_user_model()
logger = logging.getLogger(__name__)

OTP_EXPIRY_MINUTES = 5
OTP_RESEND_SECONDS = 60
OTP_MAX_ATTEMPTS = 5

GENERIC_MESSAGE = (
    "If an account exists with this email, "
    "a password reset code will be sent."
)


def secure_digest(purpose, user_id, value):
    return salted_hmac(
        f"grameen-health-ai.{purpose}",
        f"{user_id}:{value}",
        algorithm="sha256",
    ).hexdigest()


def send_reset_otp(email, otp):
    try:
        send_mail(
            subject="Grameen Health AI - Password Reset",
            message=(
                f"Your password reset OTP is: {otp}\n\n"
                "This code is valid for 5 minutes.\n"
                "Do not share this code with anyone.\n\n"
                "If you did not request a password reset, "
                "please ignore this email."
            ),
            from_email=None,
            recipient_list=[email],
            fail_silently=False,
        )
    except Exception:
        logger.warning("Password reset email delivery failed.")


class ForgotPasswordSerializer(serializers.Serializer):

    email = serializers.EmailField(
        max_length=150,
    )


class ForgotPasswordThrottle(SimpleRateThrottle):

    scope = "forgot_password"
    rate = "10/hour"

    def get_cache_key(self, request, view):
        return self.cache_format % {
            "scope": self.scope,
            "ident": self.get_ident(request),
        }


class ForgotPasswordView(APIView):

    authentication_classes = []
    permission_classes = [AllowAny]
    throttle_classes = [ForgotPasswordThrottle]

    def post(self, request):

        serializer = ForgotPasswordSerializer(
            data=request.data,
        )

        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"]

        mailer = settings.MAILERS.get("default", {})

        if (
            not settings.DEBUG
            and mailer.get("BACKEND")
            == "django.core.mail.backends.console.EmailBackend"
        ):
            return Response(
                {"detail": "Email delivery is unavailable."},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        generic_response = Response(
            {"message": GENERIC_MESSAGE},
            status=status.HTTP_200_OK,
        )

        with transaction.atomic():

            users = list(
                User.objects.select_for_update()
                .filter(email__iexact=email)
                .order_by("pk")[:2]
            )

            if len(users) != 1:
                return generic_response

            user = users[0]

            if not user.has_usable_password():
                return generic_response

            now = timezone.now()

            existing = (
                PasswordResetOTP.objects
                .select_for_update()
                .filter(user=user)
                .first()
            )

            if existing and (
                now - existing.last_sent_at
            ).total_seconds() < OTP_RESEND_SECONDS:
                return generic_response

            otp = f"{secrets.randbelow(1000000):06d}"

            PasswordResetOTP.objects.update_or_create(
                user=user,
                defaults={
                    "otp_digest": secure_digest(
                        "otp", user.pk, otp
                    ),
                    "otp_expires_at": now + timedelta(
                        minutes=OTP_EXPIRY_MINUTES
                    ),
                    "failed_attempts": 0,
                    "last_sent_at": now,
                    "otp_verified_at": None,
                    "reset_token_digest": "",
                    "reset_token_expires_at": None,
                    "password_fingerprint": secure_digest(
                        "password",
                        user.pk,
                        user.password,
                    ),
                    "consumed_at": None,
                },
            )

            transaction.on_commit(
                lambda: send_reset_otp(user.email, otp)
            )

        return generic_response



# ============================================================
# OTP VERIFICATION API
# ============================================================

from django.utils.crypto import constant_time_compare


RESET_TOKEN_EXPIRY_MINUTES = 10


class VerifyResetOTPSerializer(serializers.Serializer):

    email = serializers.EmailField(
        max_length=150,
    )

    otp = serializers.RegexField(
        regex=r"\A[0-9]{6}\Z",
        min_length=6,
        max_length=6,
        trim_whitespace=False,
        write_only=True,
    )


class VerifyResetOTPThrottle(SimpleRateThrottle):

    scope = "verify_reset_otp"
    rate = "20/hour"

    def get_cache_key(self, request, view):
        return self.cache_format % {
            "scope": self.scope,
            "ident": self.get_ident(request),
        }


class VerifyResetOTPView(APIView):

    authentication_classes = []
    permission_classes = [AllowAny]
    throttle_classes = [VerifyResetOTPThrottle]

    def post(self, request):

        serializer = VerifyResetOTPSerializer(
            data=request.data,
        )

        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"]
        otp = serializer.validated_data["otp"]

        invalid_response = Response(
            {
                "detail": (
                    "Invalid or expired OTP. "
                    "Please request a new code if necessary."
                )
            },
            status=status.HTTP_400_BAD_REQUEST,
        )

        with transaction.atomic():

            users = list(
                User.objects.select_for_update()
                .filter(email__iexact=email)
                .order_by("pk")[:2]
            )

            if len(users) != 1:
                return invalid_response

            user = users[0]

            if not user.has_usable_password():
                return invalid_response

            record = (
                PasswordResetOTP.objects
                .select_for_update()
                .filter(user=user)
                .first()
            )

            if record is None:
                return invalid_response

            now = timezone.now()

            if (
                record.otp_expires_at <= now
                or record.consumed_at is not None
                or record.otp_verified_at is not None
                or record.failed_attempts >= OTP_MAX_ATTEMPTS
            ):
                return invalid_response

            current_fingerprint = secure_digest(
                "password",
                user.pk,
                user.password,
            )

            if not constant_time_compare(
                record.password_fingerprint,
                current_fingerprint,
            ):
                return invalid_response

            submitted_digest = secure_digest(
                "otp",
                user.pk,
                otp,
            )

            if not constant_time_compare(
                record.otp_digest,
                submitted_digest,
            ):

                record.failed_attempts += 1

                record.save(
                    update_fields=[
                        "failed_attempts",
                        "updated_at",
                    ]
                )

                return invalid_response

            # Generate a cryptographically secure reset token.
            reset_token = secrets.token_urlsafe(32)

            record.otp_verified_at = now

            record.reset_token_digest = secure_digest(
                "reset_token",
                user.pk,
                reset_token,
            )

            record.reset_token_expires_at = (
                now + timedelta(
                    minutes=RESET_TOKEN_EXPIRY_MINUTES
                )
            )

            record.save(
                update_fields=[
                    "otp_verified_at",
                    "reset_token_digest",
                    "reset_token_expires_at",
                    "updated_at",
                ]
            )

        return Response(
            {
                "message": "OTP verified successfully.",
                "reset_token": reset_token,
                "expires_in": RESET_TOKEN_EXPIRY_MINUTES * 60,
            },
            status=status.HTTP_200_OK,
        )



# ============================================================
# RESET PASSWORD API
# ============================================================

from django.apps import apps
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError


class ResetPasswordSerializer(serializers.Serializer):

    email = serializers.EmailField(
        max_length=150,
    )

    reset_token = serializers.RegexField(
        regex=r"\A[A-Za-z0-9_-]{43}\Z",
        write_only=True,
        trim_whitespace=False,
    )

    new_password = serializers.CharField(
        min_length=8,
        max_length=128,
        write_only=True,
        trim_whitespace=False,
    )

    confirm_password = serializers.CharField(
        min_length=8,
        max_length=128,
        write_only=True,
        trim_whitespace=False,
    )

    def validate(self, attrs):

        if attrs["new_password"] != attrs["confirm_password"]:
            raise serializers.ValidationError({
                "confirm_password": "Passwords do not match."
            })

        return attrs


class ResetPasswordThrottle(SimpleRateThrottle):

    scope = "reset_password"
    rate = "10/hour"

    def get_cache_key(self, request, view):

        return self.cache_format % {
            "scope": self.scope,
            "ident": self.get_ident(request),
        }


class ResetPasswordView(APIView):

    authentication_classes = []
    permission_classes = [AllowAny]
    throttle_classes = [ResetPasswordThrottle]

    def post(self, request):

        serializer = ResetPasswordSerializer(
            data=request.data,
        )

        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"]
        reset_token = serializer.validated_data["reset_token"]
        new_password = serializer.validated_data["new_password"]

        invalid_response = Response(
            {
                "detail": (
                    "Invalid or expired reset token. "
                    "Please request a new password reset."
                )
            },
            status=status.HTTP_400_BAD_REQUEST,
        )

        with transaction.atomic():

            users = list(
                User.objects.select_for_update()
                .filter(email__iexact=email)
                .order_by("pk")[:2]
            )

            if len(users) != 1:
                return invalid_response

            user = users[0]

            if not user.has_usable_password():
                return invalid_response

            record = (
                PasswordResetOTP.objects
                .select_for_update()
                .filter(user=user)
                .first()
            )

            if record is None:
                return invalid_response

            now = timezone.now()

            if (
                record.otp_verified_at is None
                or record.consumed_at is not None
                or not record.reset_token_digest
                or record.reset_token_expires_at is None
                or record.reset_token_expires_at <= now
            ):
                return invalid_response

            current_fingerprint = secure_digest(
                "password",
                user.pk,
                user.password,
            )

            if not constant_time_compare(
                record.password_fingerprint,
                current_fingerprint,
            ):
                return invalid_response

            submitted_digest = secure_digest(
                "reset_token",
                user.pk,
                reset_token,
            )

            if not constant_time_compare(
                record.reset_token_digest,
                submitted_digest,
            ):
                return invalid_response

            # Validate the new password.

            try:

                validate_password(
                    new_password,
                    user=user,
                )

            except DjangoValidationError as exc:

                raise serializers.ValidationError({
                    "new_password": exc.messages
                })

            if user.check_password(new_password):
                return Response(
                    {
                        "new_password": [
                            "New password must be different "
                            "from your current password."
                        ]
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

            # Ensure token blacklist support is available.

            if not apps.is_installed(
                "rest_framework_simplejwt.token_blacklist"
            ):
                return Response(
                    {"detail": "Password reset is unavailable."},
                    status=status.HTTP_503_SERVICE_UNAVAILABLE,
                )

            from rest_framework_simplejwt.token_blacklist.models import (
                OutstandingToken,
                BlacklistedToken,
            )

            # Securely hash and save the new password.
            # Account status and role remain unchanged.

            user.set_password(new_password)

            user.save(
                update_fields=["password"]
            )

            # Revoke existing outstanding refresh tokens.

            outstanding_tokens = (
                OutstandingToken.objects
                .filter(
                    user=user,
                    expires_at__gt=now,
                )
            )

            for token in outstanding_tokens:

                BlacklistedToken.objects.get_or_create(
                    token=token,
                )

            # Consume the reset token permanently.

            record.consumed_at = now
            record.reset_token_digest = ""
            record.reset_token_expires_at = None
            record.otp_digest = ""

            record.save(
                update_fields=[
                    "consumed_at",
                    "reset_token_digest",
                    "reset_token_expires_at",
                    "otp_digest",
                    "updated_at",
                ]
            )

        return Response(
            {
                "message": (
                    "Password reset successfully. "
                    "Please log in with your new password."
                )
            },
            status=status.HTTP_200_OK,
        )

