from django.contrib.auth import get_user_model
from django.shortcuts import get_object_or_404

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import DoctorProfile


User = get_user_model()


class AdminDoctorCredentialView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request, user_id):

        admin = request.user

        if (
            admin.role != "admin"
            or admin.status != "active"
            or not admin.is_active
            or not admin.is_staff
        ):
            return Response(
                {"detail": "Administrator access required."},
                status=status.HTTP_403_FORBIDDEN,
            )

        doctor = get_object_or_404(
            User,
            id=user_id,
            role="doctor",
        )

        profile = DoctorProfile.objects.filter(
            user_id=doctor.id
        ).first()

        credentials = None

        if profile is not None:

            credentials = {
                "bmdc_registration_number":
                    profile.bmdc_registration_number,

                "specialization":
                    profile.specialization,

                "verification_status":
                    profile.verification_status,

                "verified_by":
                    profile.verified_by_id,

                "verified_at":
                    profile.verified_at,
            }

        return Response(
            {
                "message": "Doctor credentials retrieved successfully.",

                "doctor": {
                    "id": doctor.id,
                    "name": doctor.name,
                    "email": doctor.email,
                    "phone": doctor.phone,
                    "role": doctor.role,
                    "status": doctor.status,
                    "is_active": doctor.is_active,
                },

                "has_doctor_profile": profile is not None,

                "credentials": credentials,
            },
            status=status.HTTP_200_OK,
        )

