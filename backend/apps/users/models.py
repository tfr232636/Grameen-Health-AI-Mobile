from django.contrib.auth.models import AbstractUser, BaseUserManager
from django.db import models
from django.conf import settings

class UserManager(BaseUserManager):
    def create_user(self, email, password=None, **extra_fields):
        if not email:
            raise ValueError("Email is required")

        email = self.normalize_email(email)

        user = self.model(
            email=email,
            **extra_fields
        )

        user.set_password(password)
        user.save(using=self._db)

        return user

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault("is_staff", True)
        extra_fields.setdefault("is_superuser", True)
        extra_fields.setdefault("is_active", True)
        extra_fields.setdefault("role", "admin")
        extra_fields.setdefault("status", "active")

        if extra_fields.get("is_staff") is not True:
            raise ValueError("Superuser must have is_staff=True")

        if extra_fields.get("is_superuser") is not True:
            raise ValueError("Superuser must have is_superuser=True")

        return self.create_user(email, password, **extra_fields)


class User(AbstractUser):
    class Role(models.TextChoices):
        ADMIN = "admin", "Admin"
        DOCTOR = "doctor", "Doctor"
        CHW = "chw", "Community Health Worker"
        PATIENT = "patient", "Patient"

    class Status(models.TextChoices):
        ACTIVE = "active", "Active"
        INACTIVE = "inactive", "Inactive"

    username = None

    name = models.CharField(max_length=100)

    email = models.EmailField(
        max_length=150,
        unique=True
    )

    phone = models.CharField(
        max_length=30,
        blank=True,
        null=True
    )

    role = models.CharField(
        max_length=20,
        choices=Role.choices
    )

    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.ACTIVE
    )

    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = []

    objects = UserManager()

    class Meta:
        db_table = "users"

    def __str__(self):
        return f"{self.name} ({self.email})"


class DoctorProfile(models.Model):

    class VerificationStatus(models.TextChoices):
        PENDING = "pending", "Pending"
        VERIFIED = "verified", "Verified"
        REJECTED = "rejected", "Rejected"

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="doctor_profile",
    )

    bmdc_registration_number = models.CharField(
        max_length=50,
        unique=True,
    )

    specialization = models.CharField(
        max_length=120,
    )

    verification_status = models.CharField(
        max_length=20,
        choices=VerificationStatus.choices,
        default=VerificationStatus.PENDING,
    )

    verified_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="verified_doctor_profiles",
    )

    verified_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    class Meta:
        db_table = "doctor_profiles"

    def __str__(self):
        return (
            f"{self.user.name} - "
            f"{self.bmdc_registration_number}"
        )


# ============================================================
# PASSWORD RESET OTP
# ============================================================

class PasswordResetOTP(models.Model):

    user = models.OneToOneField(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="password_reset_otp",
    )

    otp_digest = models.CharField(
        max_length=64,
        editable=False,
    )

    otp_expires_at = models.DateTimeField()

    failed_attempts = models.PositiveSmallIntegerField(
        default=0,
    )

    last_sent_at = models.DateTimeField()

    otp_verified_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    reset_token_digest = models.CharField(
        max_length=64,
        blank=True,
        default="",
        editable=False,
    )

    reset_token_expires_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    password_fingerprint = models.CharField(
        max_length=64,
        editable=False,
    )

    consumed_at = models.DateTimeField(
        null=True,
        blank=True,
    )

    created_at = models.DateTimeField(
        auto_now_add=True,
    )

    updated_at = models.DateTimeField(
        auto_now=True,
    )

    class Meta:
        db_table = "password_reset_otps"

    def __str__(self):
        return f"Password reset request for user {self.user_id}"

