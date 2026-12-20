from django.db.models import Q
from django.shortcuts import get_object_or_404

from rest_framework import generics, status
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Patient

from .permissions import (
    CanAccessPatientModule,
    CanAccessPatientObject,
)

from .serializers import (
    PatientSerializer,
    PatientSelfProfileSerializer,
)

from apps.doctor_review.models import DoctorNote
from apps.doctor_review.translation_utils import approved_bangla_note
from apps.maternal.models import MaternalRecord
from apps.referrals.models import Referral
from apps.risk.models import RiskResult
from apps.triage.models import SymptomRecord


# =========================================================
# Patient List + Create
# =========================================================

def _create_linked_patient(serializer, user):
    with transaction.atomic():

        # Serialize profile creation for the same account.
        get_user_model().objects.select_for_update().get(
            pk=user.pk
        )

        if Patient.objects.filter(user=user).exists():
            raise ValidationError({
                "detail": "Patient profile already exists."
            })

        return serializer.save(
            user=user,
            created_by=user,
        )


class PatientListCreateView(
    generics.ListCreateAPIView
):

    serializer_class = PatientSerializer

    permission_classes = [
        CanAccessPatientModule,
    ]

    def get_queryset(self):
        user = self.request.user

        if user.role == "admin":
            return Patient.objects.all()

        if user.role == "chw":
            return Patient.objects.filter(
                Q(assigned_chw=user)
                |
                Q(
                    assigned_chw__isnull=True,
                    created_by=user,
                )
            ).distinct()

        if user.role == "patient":
            return Patient.objects.filter(
                user=user
            )

        return Patient.objects.none()

    def perform_create(self, serializer):

        user = self.request.user

        if user.role == "patient":

            _create_linked_patient(
                serializer,
                user,
            )

        elif user.role == "chw":

            serializer.save(
                created_by=user,
                assigned_chw=user,
            )

        elif user.role == "admin":

            serializer.save(
                created_by=user
            )


# =========================================================
# Patient Detail
# =========================================================

class PatientDetailView(
    generics.RetrieveUpdateAPIView
):

    serializer_class = PatientSerializer

    permission_classes = [
        CanAccessPatientModule,
        CanAccessPatientObject,
    ]

    def get_queryset(self):

        user = self.request.user

        if user.role == "admin":
            return Patient.objects.all()

        if user.role == "chw":
            return Patient.objects.filter(
                Q(assigned_chw=user)
                |
                Q(
                    assigned_chw__isnull=True,
                    created_by=user,
                )
            ).distinct()

        if user.role == "patient":
            return Patient.objects.filter(
                user=user
            )

        return Patient.objects.none()


# =========================================================
# Patient Clinical History
# =========================================================

class PatientHistoryView(APIView):

    permission_classes = [
        IsAuthenticated
    ]

    def get(self, request, pk):

        user = request.user

        if not user.is_active or user.status != "active":
            return Response(
                {"detail": "Active account required."},
                status=status.HTTP_403_FORBIDDEN,
            )

        patient = get_object_or_404(
            Patient,
            pk=pk,
        )

        # -------------------------------------------------
        # Data-level access control
        # -------------------------------------------------

        if user.role == "patient":

            if patient.user_id != user.id:

                return Response(
                    {
                        "detail":
                            "You can view only your own patient history."
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        elif user.role == "chw":

            # Explicit assignment takes precedence over creator access.
            is_assigned_chw = (
                patient.assigned_chw_id == user.id
            )

            # Legacy patients remain accessible to their original CHW
            # only while no CHW has been explicitly assigned.
            is_legacy_creator = (
                patient.assigned_chw_id is None
                and patient.created_by_id == user.id
            )

            if not (is_assigned_chw or is_legacy_creator):
                return Response(
                    {
                        "detail": (
                            "You are not authorized to "
                            "view this patient's history."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        elif user.role == "doctor":

            from utils.permissions import IsDoctor

            if not IsDoctor().has_permission(request, self):
                return Response(
                    {"detail": "Verified doctor access required."},
                    status=status.HTTP_403_FORBIDDEN,
                )

            # Only a referral explicitly assigned to this doctor
            # authorizes access to the patient's full history.
            # An unassigned referral in the shared doctor queue
            # does not authorize access to the entire history.
            doctor_has_access = (
                Referral.objects
                .filter(
                    patient=patient,
                    doctor=user,
                )
                .exists()
            )

            if not doctor_has_access:

                return Response(
                    {
                        "detail":
                            "You do not have access to this patient's history."
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        elif user.role != "admin":

            return Response(
                {
                    "detail":
                        "You do not have permission to view patient history."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # -------------------------------------------------
        # General symptom records
        # -------------------------------------------------

        symptom_records = (
            SymptomRecord.objects
            .filter(
                patient=patient
            )
            .order_by(
                "-created_at"
            )
        )

        general_history = []

        for record in symptom_records:

            general_history.append(
                {
                    "id":
                        record.id,

                    "symptoms_text":
                        record.symptoms_text,

                    "fever":
                        record.fever,

                    "cough":
                        record.cough,

                    "breathing_problem":
                        record.breathing_problem,

                    "chest_pain":
                        record.chest_pain,

                    "diarrhea":
                        record.diarrhea,

                    "vomiting":
                        record.vomiting,

                    "headache":
                        record.headache,

                    "weakness":
                        record.weakness,

                    "duration_days":
                        record.duration_days,

                    "temperature":
                        record.temperature,

                    "comorbidity":
                        record.comorbidity,

                    "created_at":
                        record.created_at,
                }
            )

        # -------------------------------------------------
        # Maternal records
        # -------------------------------------------------

        maternal_records = (
            MaternalRecord.objects
            .filter(
                patient=patient
            )
            .order_by(
                "-created_at"
            )
        )

        maternal_history = []

        for record in maternal_records:

            maternal_history.append(
                {
                    "id":
                        record.id,

                    "pregnancy_week":
                        record.pregnancy_week,

                    "systolic_bp":
                        record.systolic_bp,

                    "diastolic_bp":
                        record.diastolic_bp,

                    "hemoglobin":
                        record.hemoglobin,

                    "blood_sugar":
                        record.blood_sugar,

                    "body_temperature":
                        record.body_temperature,

                    "heart_rate":
                        record.heart_rate,

                    "bleeding":
                        record.bleeding,

                    "swelling":
                        record.swelling,

                    "severe_headache":
                        record.severe_headache,

                    "reduced_fetal_movement":
                        record.reduced_fetal_movement,

                    "previous_miscarriage":
                        record.previous_miscarriage,

                    "previous_c_section":
                        record.previous_c_section,

                    "previous_complication":
                        record.previous_complication,

                    "anc_visit_count":
                        record.anc_visit_count,

                    "created_at":
                        record.created_at,
                }
            )

        # -------------------------------------------------
        # Risk results
        # -------------------------------------------------

        risk_results = (
            RiskResult.objects
            .filter(
                patient=patient
            )
            .order_by(
                "-created_at"
            )
        )

        risk_history = []

        for risk in risk_results:

            risk_history.append(
                {
                    "id":
                        risk.id,

                    "case_type":
                        risk.case_type,

                    "source_record_id":
                        risk.source_record_id,

                    "risk_score":
                        risk.risk_score,

                    "risk_level":
                        risk.risk_level,

                    "main_reasons":
                        risk.main_reasons,

                    "recommendation":
                        risk.recommendation,

                    "model_name":
                        risk.model_name,

                    "created_at":
                        risk.created_at,
                }
            )

        # -------------------------------------------------
        # Referrals
        # -------------------------------------------------

        referrals = (
            Referral.objects
            .filter(
                patient=patient
            )
            .select_related(
                "doctor",
                "chw",
                "risk_result",
            )
            .prefetch_related(
                "doctor_notes__doctor",
                "doctor_notes__translations",
            )
            .order_by(
                "-created_at"
            )
        )

        referral_history = []

        for referral in referrals:

            notes = (
                DoctorNote.objects
                .filter(
                    referral=referral
                )
                .select_related(
                    "doctor"
                )
                .prefetch_related("translations")
                .order_by(
                    "-created_at"
                )
            )

            referral_history.append(
                {
                    "id":
                        referral.id,

                    "risk_result_id":
                        referral.risk_result_id,

                    "referral_type":
                        referral.referral_type,

                    "reason":
                        referral.reason,

                    "status":
                        referral.status,

                    "doctor": (
                        {
                            "id":
                                referral.doctor.id,

                            "name":
                                referral.doctor.name,
                        }
                        if referral.doctor
                        else None
                    ),

                    "chw": (
                        {
                            "id":
                                referral.chw.id,

                            "name":
                                referral.chw.name,
                        }
                        if referral.chw
                        else None
                    ),

                    "created_at":
                        referral.created_at,

                    "reviewed_at":
                        referral.reviewed_at,

                    "doctor_notes": [
                        {
                            "id":
                                note.id,

                            "doctor_id":
                                note.doctor_id,

                            "doctor_name":
                                note.doctor.name,

                            "note":
                                note.note,

                            # Never include an unapproved or modified translation.
                            "note_bn":
                                approved_bangla_note(note),

                            "created_at":
                                note.created_at,
                        }
                        for note in notes
                    ],
                }
            )

        # -------------------------------------------------
        # Combined timeline
        # -------------------------------------------------

        timeline = []

        # General assessment events

        for record in symptom_records:

            timeline.append(
                {
                    "event_type":
                        "general_triage",

                    "record_id":
                        record.id,

                    "title":
                        "General Symptom Assessment",

                    "created_at":
                        record.created_at,

                    "details": {
                        "symptoms":
                            record.symptoms_text,

                        "temperature":
                            record.temperature,
                    },
                }
            )

        # Maternal assessment events

        for record in maternal_records:

            timeline.append(
                {
                    "event_type":
                        "maternal_assessment",

                    "record_id":
                        record.id,

                    "title":
                        "Maternal Risk Assessment",

                    "created_at":
                        record.created_at,

                    "details": {
                        "pregnancy_week":
                            record.pregnancy_week,

                        "blood_pressure":
                            (
                                f"{record.systolic_bp}/"
                                f"{record.diastolic_bp}"
                            ),

                        "hemoglobin":
                            record.hemoglobin,
                    },
                }
            )

        # Risk result events

        for risk in risk_results:

            timeline.append(
                {
                    "event_type":
                        "risk_result",

                    "record_id":
                        risk.id,

                    "title":
                        f"{risk.case_type.title()} Risk Result",

                    "created_at":
                        risk.created_at,

                    "details": {
                        "risk_score":
                            risk.risk_score,

                        "risk_level":
                            risk.risk_level,

                        "recommendation":
                            risk.recommendation,
                    },
                }
            )

        # Referral events

        for referral in referrals:

            timeline.append(
                {
                    "event_type":
                        "referral",

                    "record_id":
                        referral.id,

                    "title":
                        referral.referral_type,

                    "created_at":
                        referral.created_at,

                    "details": {
                        "status":
                            referral.status,

                        "reason":
                            referral.reason,
                    },
                }
            )

            # Doctor review notes

            for note in referral.doctor_notes.all():

                timeline.append(
                    {
                        "event_type":
                            "doctor_note",

                        "record_id":
                            note.id,

                        "title":
                            "Doctor Review",

                        "created_at":
                            note.created_at,

                        "details": {
                            "doctor":
                                note.doctor.name,

                            "note":
                                note.note,

                            "note_bn":
                                approved_bangla_note(note),
                        },
                    }
                )

        # Newest first

        timeline.sort(
            key=lambda item: item[
                "created_at"
            ],
            reverse=True,
        )

        # -------------------------------------------------
        # Final response
        # -------------------------------------------------

        return Response(
            {
                "patient": {
                    "id":
                        patient.id,

                    "name":
                        patient.name,

                    "age":
                        patient.age,

                    "gender":
                        patient.gender,

                    "phone":
                        patient.phone,

                    "village":
                        patient.village,

                    "union_name":
                        patient.union_name,

                    "upazila":
                        patient.upazila,

                    "district":
                        patient.district,

                    "pregnancy_status":
                        patient.pregnancy_status,

                    "emergency_contact":
                        patient.emergency_contact,
                },

                "summary": {
                    "general_records":
                        len(
                            general_history
                        ),

                    "maternal_records":
                        len(
                            maternal_history
                        ),

                    "risk_results":
                        len(
                            risk_history
                        ),

                    "referrals":
                        len(
                            referral_history
                        ),

                    "doctor_notes":
                        sum(
                            len(
                                item[
                                    "doctor_notes"
                                ]
                            )
                            for item in referral_history
                        ),
                },

                "general_records":
                    general_history,

                "maternal_records":
                    maternal_history,

                "risk_results":
                    risk_history,

                "referrals":
                    referral_history,

                "timeline":
                    timeline,
            },
            status=status.HTTP_200_OK,
        )


# =========================================================
# Logged-in Patient Profile
#
# GET   /api/patients/me/
# POST  /api/patients/me/
# PATCH /api/patients/me/
# =========================================================

class MyPatientProfileView(APIView):

    permission_classes = [
        IsAuthenticated
    ]

    # -----------------------------------------------------
    # View own profile
    # -----------------------------------------------------

    def get(self, request):

        if request.user.role != "patient":

            return Response(
                {
                    "detail":
                        "Patient access only."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:

            patient = Patient.objects.get(
                user=request.user
            )

        except Patient.DoesNotExist:

            return Response(
                {
                    "profile_exists":
                        False,

                    "patient":
                        None,
                },
                status=status.HTTP_200_OK,
            )

        serializer = PatientSerializer(
            patient
        )

        return Response(
            {
                "profile_exists":
                    True,

                "patient":
                    serializer.data,
            },
            status=status.HTTP_200_OK,
        )

    # -----------------------------------------------------
    # Create own profile
    # -----------------------------------------------------

    def post(self, request):

        if request.user.role != "patient":

            return Response(
                {
                    "detail":
                        "Patient access only."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        if Patient.objects.filter(
            user=request.user
        ).exists():

            return Response(
                {
                    "detail":
                        "Patient profile already exists."
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = PatientSelfProfileSerializer(
            data=request.data
        )

        serializer.is_valid(
            raise_exception=True
        )

        patient = _create_linked_patient(
            serializer,
            request.user,
        )

        return Response(
            {
                "message":
                    "Patient profile created successfully.",

                "patient":
                    PatientSerializer(
                        patient
                    ).data,
            },
            status=status.HTTP_201_CREATED,
        )

    # -----------------------------------------------------
    # Update own profile
    # -----------------------------------------------------

    def patch(self, request):

        if request.user.role != "patient":

            return Response(
                {
                    "detail":
                        "Patient access only."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:

            patient = Patient.objects.get(
                user=request.user
            )

        except Patient.DoesNotExist:

            return Response(
                {
                    "detail":
                        "Patient profile does not exist."
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        serializer = PatientSelfProfileSerializer(
            patient,
            data=request.data,
            partial=True,
        )

        serializer.is_valid(
            raise_exception=True
        )

        patient = serializer.save()

        return Response(
            {
                "message":
                    "Patient profile updated successfully.",

                "patient":
                    PatientSerializer(
                        patient
                    ).data,
            },
            status=status.HTTP_200_OK,
        )

# =========================================================
# Patient Dashboard Summary
# =========================================================

class PatientDashboardSummaryView(APIView):

    permission_classes = [
        IsAuthenticated
    ]

    def get(self, request):

        if request.user.role != "patient":

            return Response(
                {
                    "detail":
                        "Patient access only."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        try:

            patient = Patient.objects.get(
                user=request.user
            )

        except Patient.DoesNotExist:

            return Response(
                {
                    "profile_exists": False,
                    "patient": None,
                    "latest_risk": None,
                    "latest_referral": None,
                    "latest_doctor_note": None,
                },
                status=status.HTTP_200_OK,
            )

        # -----------------------------------
        # Latest risk result
        # -----------------------------------

        latest_risk = (
            RiskResult.objects
            .filter(
                patient=patient
            )
            .order_by(
                "-created_at"
            )
            .first()
        )

        # -----------------------------------
        # Latest referral
        # -----------------------------------

        latest_referral = (
            Referral.objects
            .filter(
                patient=patient
            )
            .select_related(
                "doctor",
                "chw",
                "risk_result",
            )
            .order_by(
                "-created_at"
            )
            .first()
        )

        # -----------------------------------
        # Latest doctor note
        # -----------------------------------

        latest_doctor_note = (
            DoctorNote.objects
            .filter(
                referral__patient=patient
            )
            .select_related(
                "doctor",
                "referral",
            )
            .prefetch_related("translations")
            .order_by(
                "-created_at"
            )
            .first()
        )

        # -----------------------------------
        # Build response
        # -----------------------------------

        risk_data = None

        if latest_risk:

            risk_data = {
                "id":
                    latest_risk.id,

                "case_type":
                    latest_risk.case_type,

                "risk_score":
                    latest_risk.risk_score,

                "risk_level":
                    latest_risk.risk_level,

                "recommendation":
                    latest_risk.recommendation,

                "created_at":
                    latest_risk.created_at,
            }

        referral_data = None

        if latest_referral:

            referral_data = {
                "id":
                    latest_referral.id,

                "referral_type":
                    latest_referral.referral_type,

                "status":
                    latest_referral.status,

                "reason":
                    latest_referral.reason,

                "doctor": (
                    latest_referral.doctor.name
                    if latest_referral.doctor
                    else None
                ),

                "created_at":
                    latest_referral.created_at,
            }

        doctor_note_data = None

        if latest_doctor_note:

            doctor_note_data = {
                "id":
                    latest_doctor_note.id,

                "doctor":
                    latest_doctor_note.doctor.name,

                "note":
                    latest_doctor_note.note,

                "note_bn":
                    approved_bangla_note(latest_doctor_note),

                "created_at":
                    latest_doctor_note.created_at,
            }

        return Response(
            {
                "profile_exists":
                    True,

                "patient": {
                    "id":
                        patient.id,

                    "name":
                        patient.name,

                    "pregnancy_status":
                        patient.pregnancy_status,
                },

                "latest_risk":
                    risk_data,

                "latest_referral":
                    referral_data,

                "latest_doctor_note":
                    doctor_note_data,
            },
            status=status.HTTP_200_OK,
        )

# =========================================================
# ADMIN: CHW Assignment Management
# =========================================================

from django.contrib.auth import get_user_model
from django.db import transaction


class AdminCHWListView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        if (
            not user.is_active
            or getattr(user, "status", None) != "active"
            or user.role != "admin"
        ):
            return Response(
                {"detail": "Administrator access required."},
                status=status.HTTP_403_FORBIDDEN,
            )

        User = get_user_model()
        chws = User.objects.filter(
            role="chw", is_active=True, status="active"
        ).order_by("name", "id")

        return Response({
            "count": chws.count(),
            "chws": list(chws.values("id", "name", "email")),
        })


class AdminPatientCHWAssignmentView(APIView):
    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def patch(self, request, pk):
        user = request.user
        if (
            not user.is_active
            or getattr(user, "status", None) != "active"
            or user.role != "admin"
        ):
            return Response(
                {"detail": "Administrator access required."},
                status=status.HTTP_403_FORBIDDEN,
            )

        patient = get_object_or_404(
            Patient.objects.select_for_update(), pk=pk
        )

        if "assigned_chw" not in request.data:
            return Response(
                {"assigned_chw": ["This field is required."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        chw_id = request.data["assigned_chw"]
        if chw_id is None:
            chw = None
        else:
            # Reject booleans, strings, negatives and nonexistent users.
            if type(chw_id) is not int or chw_id < 1:
                return Response(
                    {"assigned_chw": ["Provide an integer CHW ID or null."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            User = get_user_model()
            chw = User.objects.filter(
                pk=chw_id,
                role="chw",
                is_active=True,
                status="active",
            ).first()
            if chw is None:
                return Response(
                    {"assigned_chw": ["Active CHW not found."]},
                    status=status.HTTP_400_BAD_REQUEST,
                )

        previous_chw_id = patient.assigned_chw_id
        patient.assigned_chw = chw
        if previous_chw_id != patient.assigned_chw_id:
            patient.save(update_fields=["assigned_chw"])

        return Response({
            "message": "Patient CHW assignment updated.",
            "previous_chw_id": previous_chw_id,
            "patient": PatientSerializer(patient).data,
        }, status=status.HTTP_200_OK)
