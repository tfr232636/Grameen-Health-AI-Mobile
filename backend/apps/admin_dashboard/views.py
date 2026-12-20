from django.db.models import Count

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.users.models import User
from apps.patients.models import Patient
from apps.triage.models import SymptomRecord
from apps.maternal.models import MaternalRecord
from apps.risk.models import RiskResult
from apps.referrals.models import Referral
from apps.alerts.models import Alert
from apps.doctor_review.models import DoctorNote


class AdminSummaryView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):

        # -----------------------------------
        # Admin-only access
        # -----------------------------------

        if request.user.role != "admin":
            return Response(
                {
                    "detail":
                        "Admin access only."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # ===================================
        # Users
        # ===================================

        users = {
            "total":
                User.objects.count(),

            "patients":
                User.objects.filter(
                    role="patient"
                ).count(),

            "chw":
                User.objects.filter(
                    role="chw"
                ).count(),

            "doctors":
                User.objects.filter(
                    role="doctor"
                ).count(),

            "admins":
                User.objects.filter(
                    role="admin"
                ).count(),
        }

        # ===================================
        # Patients
        # ===================================

        patients = {
            "total":
                Patient.objects.count(),

            "pregnant":
                Patient.objects.filter(
                    pregnancy_status="yes"
                ).count(),

            "non_pregnant":
                Patient.objects.exclude(
                    pregnancy_status="yes"
                ).count(),
        }

        # ===================================
        # Assessments
        # ===================================

        general_count = (
            SymptomRecord.objects.count()
        )

        maternal_count = (
            MaternalRecord.objects.count()
        )

        assessments = {
            "general":
                general_count,

            "maternal":
                maternal_count,

            "total":
                general_count
                + maternal_count,
        }

        # ===================================
        # Risk results
        # ===================================

        risk_query = (
            RiskResult.objects
            .values("risk_level")
            .annotate(
                count=Count("id")
            )
        )

        risk_counts = {
            item["risk_level"]:
                item["count"]
            for item in risk_query
        }

        risks = {
            "total":
                RiskResult.objects.count(),

            "low":
                risk_counts.get(
                    "Low Risk",
                    0,
                ),

            "moderate":
                risk_counts.get(
                    "Moderate Risk",
                    0,
                ),

            "high":
                risk_counts.get(
                    "High Risk",
                    0,
                ),

            "emergency":
                risk_counts.get(
                    "Emergency",
                    0,
                ),
        }

        # ===================================
        # Referrals
        # ===================================

        referral_query = (
            Referral.objects
            .values("status")
            .annotate(
                count=Count("id")
            )
        )

        referral_counts = {
            item["status"]:
                item["count"]
            for item in referral_query
        }

        referrals = {
            "total":
                Referral.objects.count(),

            "pending":
                referral_counts.get(
                    "pending",
                    0,
                ),

            "reviewed":
                referral_counts.get(
                    "reviewed",
                    0,
                ),

            "completed":
                referral_counts.get(
                    "completed",
                    0,
                ),
        }

        # ===================================
        # Alerts
        # ===================================

        alerts = {
            "total":
                Alert.objects.count(),

            "unread":
                Alert.objects.filter(
                    status="unread"
                ).count(),

            "read":
                Alert.objects.filter(
                    status="read"
                ).count(),
        }

        # ===================================
        # Doctor Reviews
        # ===================================

        doctor_reviews = {
            "total_notes":
                DoctorNote.objects.count(),
        }

        # ===================================
        # Latest risk results
        # ===================================

        latest_risks = []

        latest_risk_queryset = (
            RiskResult.objects
            .select_related(
                "patient"
            )
            .order_by(
                "-created_at"
            )[:5]
        )

        for risk in latest_risk_queryset:

            latest_risks.append(
                {
                    "id":
                        risk.id,

                    "patient_id":
                        risk.patient_id,

                    "patient_name":
                        risk.patient.name,

                    "case_type":
                        risk.case_type,

                    "risk_score":
                        risk.risk_score,

                    "risk_level":
                        risk.risk_level,

                    "created_at":
                        risk.created_at,
                }
            )

        # ===================================
        # Final response
        # ===================================

        return Response(
            {
                "users":
                    users,

                "patients":
                    patients,

                "assessments":
                    assessments,

                "risks":
                    risks,

                "referrals":
                    referrals,

                "alerts":
                    alerts,

                "doctor_reviews":
                    doctor_reviews,

                "latest_risks":
                    latest_risks,
            },
            status=status.HTTP_200_OK,
        )