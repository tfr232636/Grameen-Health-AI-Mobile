from rest_framework.permissions import BasePermission


# ============================================================
# PATIENT MODULE PERMISSION
# ============================================================

class CanAccessPatientModule(BasePermission):

    message = (
        "You do not have permission "
        "to access patient management."
    )

    def has_permission(self, request, view):

        user = request.user

        if not user or not user.is_authenticated:
            return False

        if not user.is_active:
            return False

        if user.status != "active":
            return False

        return user.role in [
            "patient",
            "chw",
            "admin",
        ]


# ============================================================
# PATIENT OBJECT PERMISSION
# ============================================================

class CanAccessPatientObject(BasePermission):

    message = (
        "You do not have permission "
        "to access this patient."
    )

    def has_object_permission(
        self,
        request,
        view,
        obj,
    ):

        user = request.user

        if not user or not user.is_authenticated:
            return False

        if not user.is_active:
            return False

        if user.status != "active":
            return False

        # ----------------------------------------------------
        # ADMIN
        # ----------------------------------------------------

        if user.role == "admin":
            return True

        # ----------------------------------------------------
        # PATIENT
        # ----------------------------------------------------

        if user.role == "patient":
            return obj.user_id == user.id

        # ----------------------------------------------------
        # COMMUNITY HEALTH WORKER
        # ----------------------------------------------------

        if user.role == "chw":

            # Explicitly assigned CHW
            is_assigned_chw = (
                obj.assigned_chw_id == user.id
            )

            # Legacy CHW-created patient
            # Only when no explicit assignment exists
            is_legacy_creator = (
                obj.assigned_chw_id is None
                and obj.created_by_id == user.id
            )

            return (
                is_assigned_chw
                or is_legacy_creator
            )

        # ----------------------------------------------------
        # OTHER ROLES
        # ----------------------------------------------------

        return False