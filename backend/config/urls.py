from django.contrib import admin
from django.urls import include, path


urlpatterns = [
    path(
        "admin/",
        admin.site.urls
    ),

    path(
        "api/auth/",
        include("apps.users.urls")
    ),

    path(
        "api/patients/",
        include("apps.patients.urls")
    ),

    path(
        "api/triage/",
        include("apps.triage.urls")
    ),

    path(
        "api/triage/maternal/",
        include("apps.maternal.urls")
    ),

    path(
        "api/doctor/",
        include("apps.doctor_review.urls")
    ),

    path(
        "api/chw/",
        include("apps.alerts.urls")
    ),

    path(
    "api/admin/",
    include(
        "apps.admin_dashboard.urls"
    ),
),
]