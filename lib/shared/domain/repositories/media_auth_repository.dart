abstract interface class MediaAuthRepository {
  Future<void> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();
}