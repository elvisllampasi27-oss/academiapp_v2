import 'package:academiapp_v2/core/opciones_firebase.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _base = FirebaseOptions(
  apiKey: 'clave',
  appId: '1:2:web:3',
  messagingSenderId: '2',
  projectId: 'sinchi-165c8',
  authDomain: 'sinchi-165c8.firebaseapp.com',
);

void main() {
  test('entrando por web.app, Google se abre en web.app', () {
    final o = opcionesParaDominio(_base, 'sinchi-165c8.web.app');
    expect(o.authDomain, 'sinchi-165c8.web.app');
    expect(o.projectId, 'sinchi-165c8');
  });

  test('entrando por firebaseapp.com, queda igual', () {
    final o = opcionesParaDominio(_base, 'sinchi-165c8.firebaseapp.com');
    expect(o.authDomain, 'sinchi-165c8.firebaseapp.com');
  });

  test('en localhost u otro dominio no se toca', () {
    expect(
      opcionesParaDominio(_base, 'localhost').authDomain,
      _base.authDomain,
    );
    expect(
      opcionesParaDominio(_base, 'otro.web.app').authDomain,
      _base.authDomain,
    );
  });
}
