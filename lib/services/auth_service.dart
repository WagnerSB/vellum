import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Login com Google, popup na web e nativo no celular
  Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      return _auth.signInWithPopup(GoogleAuthProvider());
    }

    final google = GoogleSignIn.instance;
    await google.initialize(
      serverClientId:
          AppConfig.hasGoogleClientId ? AppConfig.googleWebClientId : null,
    );
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.unknownError,
        description: 'O Google não devolveu um token de identificação.',
      );
    }
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }
}

// Traduz os erros de login
String authErrorText(Object error) {
  if (error is GoogleSignInException) {
    return switch (error.code) {
      GoogleSignInExceptionCode.canceled => 'Login com Google cancelado.',
      GoogleSignInExceptionCode.clientConfigurationError =>
        'O Google ainda não está configurado neste app.',
      _ => 'Não foi possível entrar com o Google. Tente de novo.',
    };
  }

  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'invalid-email' => 'Esse e-mail não parece válido.',
      'user-disabled' => 'Esta conta foi desativada.',
      'user-not-found' => 'Não há conta com esse e-mail.',
      'wrong-password' || 'invalid-credential' => 'Senha incorreta.',
      'email-already-in-use' => 'Já existe uma conta com esse e-mail.',
      'weak-password' => 'A senha precisa de pelo menos 6 caracteres.',
      'too-many-requests' => 'Muitas tentativas. Espere um pouco e tente de novo.',
      'network-request-failed' => 'Sem conexão. Confira sua internet.',
      'operation-not-allowed' =>
        'Esse método de login ainda não está ativo no Firebase.',
      'popup-closed-by-user' || 'cancelled-popup-request' =>
        'Login com Google cancelado.',
      'popup-blocked' =>
        'O navegador bloqueou a janela do Google. Libere pop-ups e tente de novo.',
      'unauthorized-domain' =>
        'Este endereço não está autorizado no Firebase.',
      'account-exists-with-different-credential' =>
        'Esse e-mail já usa outro método de login.',
      _ => 'Não foi possível concluir. Tente de novo.',
    };
  }

  return 'Não foi possível concluir. Tente de novo.';
}
