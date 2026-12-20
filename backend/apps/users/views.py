from django.contrib.auth import get_user_model
from django.db import transaction

from rest_framework import status
from rest_framework.permissions import (
    AllowAny,
    IsAuthenticated,
)
from rest_framework.response import Response
from rest_framework.views import APIView

from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView

from rest_framework_simplejwt.views import TokenRefreshView
from .token_serializers import ActiveAccountTokenRefreshSerializer

from .serializers import (
    RegisterSerializer,
    UserSerializer,
    CustomTokenObtainPairSerializer,
    AdminUserStatusSerializer,
    AdminDoctorCreateSerializer,
)

from utils.permissions import (
    IsAdmin,
    IsDoctor,
    IsCHW,
    IsPatient,
)


User = get_user_model()


# ============================================================
# REGISTER
# ============================================================
class ActiveAccountTokenRefreshView(TokenRefreshView):
    serializer_class = ActiveAccountTokenRefreshSerializer

class RegisterView(APIView):

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):

        serializer = RegisterSerializer(
            data=request.data
        )

        serializer.is_valid(
            raise_exception=True
        )

        user = serializer.save()

        if user.role == "doctor":
            message = (
                "Registration successful. "
                "Your Doctor account is awaiting "
                "professional credential verification "
                "and administrator approval."
            )

        elif user.role == "chw":
         message = (
                "Registration successful. "
                "Your CHW account is awaiting "
                "administrator approval."
            )

        else:
            message = "Account created successfully."

        return Response(
            {
                "message": message,
                "user": UserSerializer(user).data,
            },
            status=status.HTTP_201_CREATED,
        )


# ============================================================
# LOGIN
# ============================================================

class CustomLoginView(TokenObtainPairView):

    permission_classes = [AllowAny]

    serializer_class = (
        CustomTokenObtainPairSerializer
    )


# ============================================================
# CURRENT USER
# ============================================================

class MeView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request):

        if (
            not request.user.is_active
            or request.user.status != "active"
        ):
            return Response(
                {"detail": "Account is inactive."},
                status=status.HTTP_403_FORBIDDEN,
            )

        return Response(
            UserSerializer(request.user).data,
            status=status.HTTP_200_OK,
        )


# ============================================================
# LOGOUT
# ============================================================

class LogoutView(APIView):

    permission_classes = [IsAuthenticated]

    def post(self, request):

        refresh_token = request.data.get(
            "refresh"
        )

        if not refresh_token:

            return Response(
                {
                    "detail":
                    "Refresh token is required."
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:

            token = RefreshToken(
                refresh_token
            )

            token.blacklist()

            return Response(
                {
                    "message":
                    "Logout successful."
                },
                status=status.HTTP_200_OK,
            )

        except Exception:

            return Response(
                {
                    "detail":
                    "Invalid refresh token."
                },
                status=status.HTTP_400_BAD_REQUEST,
            )


# ============================================================
# ADMIN USER LIST
# ============================================================

class AdminUserListView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request):

        user = request.user

        if (
            not user.is_active
            or user.status != "active"
            or user.role != "admin"
        ):
            return Response(
                {
                    "detail":
                    "Administrator access required."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # Admin accounts are excluded from
        # routine account management.

        users = (
            User.objects
            .filter(
                role__in=[
                    "patient",
                    "chw",
                    "doctor",
                ]
            )
            .order_by(
                "role",
                "name",
                "id",
            )
        )

        serializer = UserSerializer(
            users,
            many=True,
        )

        return Response(
            {
                "count": users.count(),
                "users": serializer.data,
            },
            status=status.HTTP_200_OK,
        )


# ============================================================
# ADMIN ACTIVATE / DEACTIVATE ACCOUNT
# ============================================================

class AdminUserStatusView(APIView):

    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def patch(self, request, pk):

        admin = request.user

        if (
            not admin.is_active
            or admin.status != "active"
            or admin.role != "admin"
        ):
            return Response(
                {
                    "detail":
                    "Administrator access required."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = AdminUserStatusSerializer(
            data=request.data
        )

        serializer.is_valid(
            raise_exception=True
        )

        try:

            user = (
                User.objects
                .select_for_update()
                .get(
                    pk=pk,
                    role__in=[
                        "patient",
                        "chw",
                        "doctor",
                    ],
                )
            )

        except User.DoesNotExist:

            return Response(
                {
                    "detail":
                    "User not found."
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        new_status = (
            serializer.validated_data["status"]
        )
        # Doctor accounts must be professionally verified
        # before an administrator can activate them.

        if user.role == "doctor" and new_status == "active":

            from .models import DoctorProfile

            doctor_verified = DoctorProfile.objects.filter(
                user=user,
                verification_status="verified",
                verified_by__isnull=False,
                verified_at__isnull=False,
            ).exists()

            if not doctor_verified:
                return Response(
                    {
                        "detail": (
                            "Doctor credentials must be verified "
                            "before account activation."
                        )
                    },
                    status=status.HTTP_400_BAD_REQUEST,
                )

        user.status = new_status

        # Sync Django's built-in account flag
        # with our application-level status.

        user.is_active = (
            new_status == "active"
        )

        user.save(
            update_fields=[
                "status",
                "is_active",
            ]
        )

        return Response(
            {
                "message":
                    "User status updated successfully.",

                "user":
                    UserSerializer(user).data,
            },
            status=status.HTTP_200_OK,
        )


# ============================================================
# EXISTING ROLE TEST APIs
# ============================================================

class AdminTestView(APIView):

    permission_classes = [IsAdmin]

    def get(self, request):

        return Response({
            "message": "Admin access granted.",
            "role": request.user.role,
        })


class DoctorTestView(APIView):

    permission_classes = [IsDoctor]

    def get(self, request):

        return Response({
            "message": "Doctor access granted.",
            "role": request.user.role,
        })


class CHWTestView(APIView):

    permission_classes = [IsCHW]

    def get(self, request):

        return Response({
            "message": "CHW access granted.",
            "role": request.user.role,
        })


class PatientTestView(APIView):

    permission_classes = [IsPatient]

    def get(self, request):

        return Response({
            "message": "Patient access granted.",
            "role": request.user.role,
        })
    # ============================================================
# ADMIN DOCTOR CREDENTIAL VERIFICATION
# ============================================================

class AdminDoctorVerificationView(APIView):

    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def patch(self, request, pk):

        from django.utils import timezone
        from .models import DoctorProfile

        admin = request.user

        # Only active administrators can verify doctors.
        if (
            not admin.is_active
            or not admin.is_staff
            or admin.status != "active"
            or admin.role != "admin"
        ):
            return Response(
                {"detail": "Administrator access required."},
                status=status.HTTP_403_FORBIDDEN,
            )

        new_verification_status = request.data.get(
            "verification_status"
        )

        if new_verification_status not in [
            "verified",
            "rejected",
        ]:
            return Response(
                {
                    "detail": (
                        "verification_status must be "
                        "'verified' or 'rejected'."
                    )
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            profile = (
                DoctorProfile.objects
                .select_related("user")
                .select_for_update()
                .get(
                    user_id=pk,
                    user__role="doctor",
                )
            )

        except DoctorProfile.DoesNotExist:
            return Response(
                {"detail": "Doctor profile not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if new_verification_status == "verified":

            profile.verification_status = "verified"
            profile.verified_by = admin
            profile.verified_at = timezone.now()

        else:

            profile.verification_status = "rejected"
            profile.verified_by = None
            profile.verified_at = None

            # Rejected doctors must not retain access.
            doctor = profile.user
            doctor.status = "inactive"
            doctor.is_active = False

            doctor.save(
                update_fields=[
                    "status",
                    "is_active",
                ]
            )

        profile.save(
            update_fields=[
                "verification_status",
                "verified_by",
                "verified_at",
            ]
        )

        return Response(
            {
                "message": "Doctor verification status updated.",
                "doctor_id": profile.user_id,
                "verification_status": profile.verification_status,
                "account_status": profile.user.status,
            },
            status=status.HTTP_200_OK,
        )
# ============================================================
# ADMIN CREATES DOCTOR ACCOUNT
# ============================================================

class AdminDoctorCreateView(APIView):

    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request):

        admin = request.user

        # Only active staff administrators can create doctors.
        if (
            not admin.is_active
            or not admin.is_staff
            or admin.status != "active"
            or admin.role != "admin"
        ):
            return Response(
                {
                    "detail": "Administrator access required."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = AdminDoctorCreateSerializer(
            data=request.data
        )

        serializer.is_valid(
            raise_exception=True
        )

        doctor = serializer.save()

        return Response(
            {
                "message": (
                    "Doctor account created successfully. "
                    "Professional credential verification "
                    "and administrator approval are required."
                ),
                "user": UserSerializer(doctor).data,
                "verification_status": (
                    doctor.doctor_profile.verification_status
                ),
            },
            status=status.HTTP_201_CREATED,
        )
