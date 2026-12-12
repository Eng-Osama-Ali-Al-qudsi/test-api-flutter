abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://testapi13.runasp.net',
  );
  static const login = String.fromEnvironment(
    'API_LOGIN_PATH',
    defaultValue: '/login',
  );
  static const register = String.fromEnvironment(
    'API_REGISTER_PATH',
    defaultValue: '/register',
  );
  static const refresh = String.fromEnvironment(
    'API_REFRESH_PATH',
    defaultValue: '/refresh',
  );
  static const categories = String.fromEnvironment(
    'API_CATEGORIES_PATH',
    defaultValue: '/api/Categories',
  );
  static const healthPath = String.fromEnvironment(
    'API_HEALTH_PATH',
    defaultValue: categories,
  );
  static const categoryNameField = String.fromEnvironment(
    'API_CATEGORY_NAME_FIELD',
    defaultValue: 'name',
  );
  static const idempotencyEnabled = bool.fromEnvironment(
    'API_IDEMPOTENCY_ENABLED',
    defaultValue: false,
  );
  static const refreshEnabled = bool.fromEnvironment(
    'API_REFRESH_ENABLED',
    defaultValue: true,
  );
}
