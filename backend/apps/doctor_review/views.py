import hashlib

from django.db import transaction
from django.shortcuts import get_object_or_404
from django.db.models import F, Q
from django.utils import timezone

from rest_framework import status
from rest_framework.generics import ListAPIView
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.maternal.models import MaternalRecord
from apps.referrals.models import Referral
from apps.triage.models import SymptomRecord

from utils.permissions import IsDoctor

from .models import DoctorNote, DoctorNoteTranslation
from .serializers import (
    DoctorReferralSerializer,
    DoctorNoteSerializer,
    DoctorNoteTranslationDraftSerializer,
)

class DoctorReferredCasesView(ListAPIView):
    serializer_class = DoctorReferralSerializer
    permission_classes = [IsDoctor]

    def get_queryset(self):
        user = self.request.user

        return (
            Referral.objects
            .filter(
                Q(
                    doctor__isnull=True,
                    status="pending",
                    referral_type__in=[
                        "Doctor Consultation",
                        "Emergency Referral",
                    ],
                )
                | Q(doctor=user)
            )
            .filter(
                risk_result__patient_id=F("patient_id")
            )
            .select_related(
                "patient",
                "risk_result",
                "doctor",
                "chw",
            )
            .order_by("-created_at")
        )
class DoctorCaseDetailView(APIView):
    permission_classes = [IsDoctor]

    def get(self, request, pk):

        try:
            referral = (
                Referral.objects
                .select_related(
                    "patient",
                    "risk_result",
                    "doctor",
                    "chw",
                )
                .get(pk=pk)
            )

        except Referral.DoesNotExist:
            return Response(
                {
                    "detail":
                    "Referral not found."
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        # A referral can be unassigned or assigned
        # to the current doctor.
        if (
            referral.risk_result.patient_id
            != referral.patient_id
        ):
            return Response(
                {"detail": "Invalid referral linkage."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if referral.doctor_id is None and (
            referral.referral_type not in [
                "Doctor Consultation",
                "Emergency Referral",
            ]
            or referral.status != "pending"
        ):
            return Response(
                {"detail": "Referral not available."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if (
            referral.doctor_id
            and referral.doctor_id != request.user.id
        ):
            return Response(
                {
                    "detail":
                    "This referral is assigned to another doctor."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        patient = referral.patient
        risk = referral.risk_result

        source_record = None

        # --------------------------------
        # General source data
        # --------------------------------

        if risk.case_type == "general":

            try:
                symptom = SymptomRecord.objects.get(
                    id=risk.source_record_id,
                    patient_id=patient.id,
                )

                source_record = {
                    "type": "general",
                    "symptoms_text":
                        symptom.symptoms_text,
                    "fever":
                        symptom.fever,
                    "cough":
                        symptom.cough,
                    "breathing_problem":
                        symptom.breathing_problem,
                    "chest_pain":
                        symptom.chest_pain,
                    "diarrhea":
                        symptom.diarrhea,
                    "vomiting":
                        symptom.vomiting,
                    "headache":
                        symptom.headache,
                    "weakness":
                        symptom.weakness,
                    "duration_days":
                        symptom.duration_days,
                    "temperature":
                        symptom.temperature,
                    "comorbidity":
                        symptom.comorbidity,
                }

            except SymptomRecord.DoesNotExist:
                source_record = None

        # --------------------------------
        # Maternal source data
        # --------------------------------

        elif risk.case_type == "maternal":

            try:
                maternal = MaternalRecord.objects.get(
                    id=risk.source_record_id,
                    patient_id=patient.id,
                )

                source_record = {
                    "type": "maternal",
                    "pregnancy_week":
                        maternal.pregnancy_week,
                    "systolic_bp":
                        maternal.systolic_bp,
                    "diastolic_bp":
                        maternal.diastolic_bp,
                    "hemoglobin":
                        maternal.hemoglobin,
                    "blood_sugar":
                        maternal.blood_sugar,
                    "body_temperature":
                        maternal.body_temperature,
                    "heart_rate":
                        maternal.heart_rate,
                    "bleeding":
                        maternal.bleeding,
                    "swelling":
                        maternal.swelling,
                    "severe_headache":
                        maternal.severe_headache,
                    "reduced_fetal_movement":
                        maternal.reduced_fetal_movement,
                    "previous_miscarriage":
                        maternal.previous_miscarriage,
                    "previous_c_section":
                        maternal.previous_c_section,
                    "previous_complication":
                        maternal.previous_complication,
                    "anc_visit_count":
                        maternal.anc_visit_count,
                }

            except MaternalRecord.DoesNotExist:
                source_record = None

        notes = DoctorNote.objects.filter(
            referral=referral
        ).select_related(
            "doctor"
        ).prefetch_related("translations")

        return Response(
            {
                "referral": {
                    "id":
                        referral.id,
                    "referral_type":
                        referral.referral_type,
                    "status":
                        referral.status,
                    "reason":
                        referral.reason,
                    "created_at":
                        referral.created_at,
                    "reviewed_at":
                        referral.reviewed_at,
                },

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

                "risk_result": {
                    "id":
                        risk.id,
                    "case_type":
                        risk.case_type,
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
                },

                "source_record":
                    source_record,

                "doctor_notes":
                    DoctorNoteSerializer(
                        notes,
                        many=True,
                    ).data,
            },
            status=status.HTTP_200_OK,
        )
class DoctorReviewView(APIView):
    permission_classes = [IsDoctor]

    @transaction.atomic
    def post(self, request, pk):

        try:
            referral = Referral.objects.select_for_update().get(
                pk=pk
            )

        except Referral.DoesNotExist:
            return Response(
                {
                    "detail":
                    "Referral not found."
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        if (
            referral.risk_result.patient_id
            != referral.patient_id
        ):
            return Response(
                {"detail": "Invalid referral linkage."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if referral.doctor_id is None and (
            referral.referral_type not in [
                "Doctor Consultation",
                "Emergency Referral",
            ]
            or referral.status != "pending"
        ):
            return Response(
                {"detail": "Referral not available."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if (
            referral.doctor_id
            and referral.doctor_id != request.user.id
        ):
            return Response(
                {
                    "detail":
                    "This referral is assigned to another doctor."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        raw_note = request.data.get("note", "")

        if not isinstance(raw_note, str):
            return Response(
                {"note": ["Doctor note must be text."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        note_text = raw_note.strip()

        if len(note_text) > 6000:
            return Response(
                {"note": ["Maximum 6000 characters allowed."]},
                status=status.HTTP_400_BAD_REQUEST,
            )

        new_status = request.data.get(
            "status",
            "reviewed",
        )

        allowed_statuses = [
            "reviewed",
            "completed",
        ]

        if not note_text:
            return Response(
                {
                    "note":
                    [
                        "Doctor note is required."
                    ]
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if new_status not in allowed_statuses:
            return Response(
                {
                    "status":
                    [
                        "Status must be reviewed or completed."
                    ]
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        if (
            referral.status == "completed"
            and new_status == "reviewed"
        ):
            return Response(
                {"detail": "Completed referral cannot be reopened."},
                status=status.HTTP_409_CONFLICT,
            )

        # Assign referral to first doctor who reviews it.
        if referral.doctor_id is None:
            referral.doctor = request.user

        referral.status = new_status

        if referral.reviewed_at is None:
            referral.reviewed_at = timezone.now()

        referral.save(
            update_fields=[
                "doctor",
                "status",
                "reviewed_at",
            ]
        )

        note = DoctorNote.objects.create(
            referral=referral,
            doctor=request.user,
            note=note_text,
        )

        return Response(
            {
                "message":
                    "Doctor review saved successfully.",

                "referral": {
                    "id":
                        referral.id,
                    "status":
                        referral.status,
                    "doctor_id":
                        referral.doctor_id,
                    "reviewed_at":
                        referral.reviewed_at,
                },

                "doctor_note":
                    DoctorNoteSerializer(
                        note
                    ).data,
            },
            status=status.HTTP_201_CREATED,
        )

# =========================================================
# DOCTOR-OWNED BANGLA TRANSLATION DRAFT + REVIEW
# Permissions are object-level as well as role-level.
# =========================================================


def _note_hash(text):
    return hashlib.sha256((text or "").encode("utf-8")).hexdigest()


def _doctor_owned_note(request, pk, lock=False):
    # Never permit another doctor to edit/review notes or a reassigned case.
    notes = DoctorNote.objects.filter(
        pk=pk,
        doctor=request.user,
        referral__doctor=request.user,
    ).select_related("referral")
    if lock:
        notes = notes.select_for_update()
    return get_object_or_404(notes)


def _translation_payload(translation):
    if translation is None:
        return None
    return {
        "id": translation.id,
        "language": translation.language,
        "translated_text": translation.translated_text,
        "translation_source": translation.translation_source,
        "status": translation.status,
        "is_current_approved": translation.is_current_approved,
        "approved_by": translation.approved_by_id,
        "approved_at": translation.approved_at,
        "updated_at": translation.updated_at,
    }


class DoctorNoteBanglaTranslationView(APIView):
    """GET own translation and PUT to create/replace an unapproved draft."""
    permission_classes = [IsDoctor]

    def get(self, request, pk):
        note = _doctor_owned_note(request, pk)
        translation = DoctorNoteTranslation.objects.filter(
            doctor_note=note, language="bn"
        ).first()
        return Response({
            "doctor_note_id": note.pk,
            "original_note": note.note,
            "translation": _translation_payload(translation),
        })

    @transaction.atomic
    def put(self, request, pk):
        note = _doctor_owned_note(request, pk, lock=True)
        serializer = DoctorNoteTranslationDraftSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        translation, created = DoctorNoteTranslation.objects.get_or_create(
            doctor_note=note,
            language="bn",
            defaults={
                "translated_text": serializer.validated_data["translated_text"],
                "source_note_sha256": _note_hash(note.note),
                "approved_text_sha256": "",
                "translation_source": DoctorNoteTranslation.TranslationSource.MANUAL,
                "status": DoctorNoteTranslation.TranslationStatus.DRAFT,
            },
        )
        if not created:
            translation.translated_text = serializer.validated_data["translated_text"]
            translation.source_note_sha256 = _note_hash(note.note)
            translation.approved_text_sha256 = ""
            translation.translation_source = DoctorNoteTranslation.TranslationSource.MANUAL
            translation.status = DoctorNoteTranslation.TranslationStatus.DRAFT
            translation.approved_by = None
            translation.approved_at = None
            translation.save(update_fields=[
                "translated_text", "source_note_sha256",
                "approved_text_sha256", "translation_source",
                "status", "approved_by", "approved_at", "updated_at",
            ])

        return Response(
            {
                "message": "Translation saved as a draft. Doctor approval is required.",
                "doctor_note_id": note.pk,
                "translation": _translation_payload(translation),
            },
            status=status.HTTP_201_CREATED if created else status.HTTP_200_OK,
        )


class DoctorNoteBanglaApprovalView(APIView):
    """Explicit approval by the doctor who authored the original note."""
    permission_classes = [IsDoctor]

    @transaction.atomic
    def post(self, request, pk):
        note = _doctor_owned_note(request, pk, lock=True)
        translation = get_object_or_404(
            DoctorNoteTranslation.objects.select_for_update(),
            doctor_note=note,
            language="bn",
        )
        if translation.status != DoctorNoteTranslation.TranslationStatus.DRAFT:
            return Response(
                {"detail": "Only draft translations can be approved."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if not translation.translated_text.strip():
            return Response(
                {"detail": "Translation text is empty."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if translation.source_note_sha256 != _note_hash(note.note):
            return Response(
                {"detail": "Original note changed; save a new draft first."},
                status=status.HTTP_409_CONFLICT,
            )

        translation.approved_text_sha256 = _note_hash(translation.translated_text)
        translation.approved_by = request.user
        translation.approved_at = timezone.now()
        translation.status = DoctorNoteTranslation.TranslationStatus.APPROVED
        translation.save(update_fields=[
            "approved_text_sha256", "approved_by", "approved_at",
            "status", "updated_at",
        ])
        return Response({
            "message": "Bangla translation approved.",
            "doctor_note_id": note.pk,
            "translation": _translation_payload(translation),
        })


class DoctorNoteBanglaRejectionView(APIView):
    """Reject a draft; it will never appear in patient-facing responses."""
    permission_classes = [IsDoctor]

    @transaction.atomic
    def post(self, request, pk):
        note = _doctor_owned_note(request, pk, lock=True)
        translation = get_object_or_404(
            DoctorNoteTranslation.objects.select_for_update(),
            doctor_note=note,
            language="bn",
        )
        if translation.status != DoctorNoteTranslation.TranslationStatus.DRAFT:
            return Response(
                {"detail": "Only draft translations can be rejected."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        translation.status = DoctorNoteTranslation.TranslationStatus.REJECTED
        translation.approved_by = None
        translation.approved_at = None
        translation.approved_text_sha256 = ""
        translation.save(update_fields=[
            "status", "approved_by", "approved_at",
            "approved_text_sha256", "updated_at",
        ])
        return Response({
            "message": "Bangla translation rejected.",
            "doctor_note_id": note.pk,
            "translation": _translation_payload(translation),
        })
