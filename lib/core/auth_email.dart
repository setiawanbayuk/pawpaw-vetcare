/// Email internal untuk Firebase Authentication (username@domain).
class AuthEmail {
  static const domain = 'pawpaw.vetcare';

  static String fromUsername(String username) {
    return '${username.trim().toLowerCase()}@$domain';
  }

  static String usernameFromEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return email.toLowerCase();
    return email.substring(0, at).toLowerCase();
  }
}
