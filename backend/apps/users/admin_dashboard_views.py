from django.contrib.auth import get_user_model
from django.db.models import Count, Q

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView


User = get_user_model()


class AdminDashboardStatsView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request):

        admin = request.user

        if (
            admin.role != "admin"
            or admin.status != "active"
            or not admin.is_active
            or not admin.is_staff
        ):
            return Response(
                {
                    "detail": "Administrator access required."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        active_filter = Q(
            status="active",
            is_active=True,
        )

        statistics = User.objects.aggregate(

            total_users=Count("id"),

            total_patients=Count(
                "id",
                filter=Q(role="patient"),
            ),

            total_chws=Count(
                "id",
                filter=Q(role="chw"),
            ),

            total_doctors=Count(
                "id",
                filter=Q(role="doctor"),
            ),

            total_admins=Count(
                "id",
                filter=Q(role="admin"),
            ),

            active_users=Count(
                "id",
                filter=active_filter,
            ),

            active_patients=Count(
                "id",
                filter=Q(role="patient") & active_filter,
            ),

            active_chws=Count(
                "id",
                filter=Q(role="chw") & active_filter,
            ),

            active_doctors=Count(
                "id",
                filter=Q(role="doctor") & active_filter,
            ),

            pending_doctor_verifications=Count(
                "id",
                filter=Q(
                    role="doctor",
                    doctor_profile__verification_status="pending",
                ),
            ),

            verified_doctors=Count(
                "id",
                filter=Q(
                    role="doctor",
                    doctor_profile__verification_status="verified",
                ),
            ),

            rejected_doctors=Count(
                "id",
                filter=Q(
                    role="doctor",
                    doctor_profile__verification_status="rejected",
                ),
            ),

            verified_inactive_doctors=Count(
                "id",
                filter=Q(
                    role="doctor",
                    doctor_profile__verification_status="verified",
                ) & ~active_filter,
            ),

            doctors_without_profile=Count(
                "id",
                filter=Q(
                    role="doctor",
                    doctor_profile__isnull=True,
                ),
            ),
        )

        statistics["inactive_users"] = (
            statistics["total_users"]
            - statistics["active_users"]
        )

        statistics["inactive_patients"] = (
            statistics["total_patients"]
            - statistics["active_patients"]
        )

        statistics["inactive_chws"] = (
            statistics["total_chws"]
            - statistics["active_chws"]
        )

        statistics["inactive_doctors"] = (
            statistics["total_doctors"]
            - statistics["active_doctors"]
        )

        return Response(
            {
                "message": "Admin dashboard statistics retrieved.",
                "statistics": statistics,
            },
            status=status.HTTP_200_OK,
        )

