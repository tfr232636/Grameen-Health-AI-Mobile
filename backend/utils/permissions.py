from rest_framework.permissions import BasePermission


def is_active_user(user):
    return (
        user
        and user.is_authenticated
        and user.is_active
        and getattr(user, "status", None) == "active"
    )


class IsAdmin(BasePermission):
    message = "Admin access only."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role == "admin"
        )


class IsDoctor(BasePermission):
    message = "Active verified doctor access only."

    def has_permission(self, request, view):
        user = request.user

        if not (
            is_active_user(user)
            and user.role == "doctor"
        ):
            return False

        from apps.users.models import DoctorProfile

        return DoctorProfile.objects.filter(
            user=user,
            verification_status="verified",
        ).exists()


class IsCHW(BasePermission):
    message = "Community Health Worker access only."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role == "chw"
        )


class IsPatient(BasePermission):
    message = "Patient access only."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role == "patient"
        )


class IsAdminOrDoctor(BasePermission):
    message = "Admin or Doctor access only."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role in ["admin", "doctor"]
        )


class IsAdminOrCHW(BasePermission):
    message = "Admin or CHW access only."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role in ["admin", "chw"]
        )


class CanSubmitPatientData(BasePermission):
    message = "You do not have permission to submit patient data."

    def has_permission(self, request, view):
        return (
            is_active_user(request.user)
            and request.user.role in [
                "patient",
                "chw",
                "admin",
            ]
        )