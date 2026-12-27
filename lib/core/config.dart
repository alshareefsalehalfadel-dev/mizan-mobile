class MizanConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'MIZAN_API_BASE_URL',
    defaultValue: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
  );

  static const bool enableExternalSyriaPayments = bool.fromEnvironment(
    'ENABLE_EXTERNAL_SYRIA_PAYMENTS',
    defaultValue: false,
  );

  static const String shamCashRecipient = 'أحمد حسن مكيس';
  static const String shamCashAddress = '0b3c0acea53ce8341fe9875c2aedf83f';

  static const int maxMealsPerMonth = 150;
  static const int maxPhotosPerMeal = 3;
  static const int maxPhotosPerMonth = 450;
  static const int maxCoachMessagesPerMonth = 300;
  static const int maxUploadBytes = 450 * 1024;
}
