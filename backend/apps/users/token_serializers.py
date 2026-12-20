from rest_framework import serializers
from django.contrib.auth import get_user_model
from rest_framework_simplejwt.serializers import (
    TokenRefreshSerializer,
)
from rest_framework_simplejwt.settings import api_settings


User = get_user_model()


class ActiveAccountTokenRefreshSerializer(
    TokenRefreshSerializer
):
    def validate(self, attrs):

        refresh = self.token_class(
            attrs["refresh"]
        )

        user_id = refresh.payload.get(
            api_settings.USER_ID_CLAIM
        )

        if user_id is None:
            raise serializers.ValidationError(
                "Invalid refresh token."
            )

        try:
            user = User.objects.get(
                **{
                    api_settings.USER_ID_FIELD: user_id
                }
            )
        except User.DoesNotExist:
            raise serializers.ValidationError(
                "Account not found."
            )

        if (
            not user.is_active
            or user.status != "active"
        ):
            raise serializers.ValidationError(
                "This account is inactive or disabled."
            )

        return super().validate(attrs)