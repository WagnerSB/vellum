import 'package:flutter/material.dart';

abstract final class VellumColors {
  static const page = Color(0xFFEFE6D2);

  static const ink = Color(0xFF1E2A32);

  static const sepia = Color(0xFF8A6E4B);

  static const verdigris = Color(0xFF4E6B63);

  static const vermillion = Color(0xFFB23A2A);

  static const night = Color(0xFF14202A);
  static const nightShade = Color(0xFF1D2C38);
  static const nightText = Color(0xFFE8DCC0);
}

abstract final class VellumFonts {
  static const display = 'IMFellEnglish';
  static const body = 'Alegreya';
  static const utility = 'AlegreyaSansSC';
}

abstract final class VellumSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  static const margin = 28.0;
}

abstract final class VellumType {
  static const cover = TextStyle(
    fontFamily: VellumFonts.display,
    fontSize: 40,
    height: 1.1,
    letterSpacing: 0.5,
    color: VellumColors.ink,
  );

  static const title = TextStyle(
    fontFamily: VellumFonts.display,
    fontSize: 28,
    height: 1.15,
    color: VellumColors.ink,
  );

  static const subtitle = TextStyle(
    fontFamily: VellumFonts.display,
    fontSize: 20,
    height: 1.25,
    color: VellumColors.ink,
  );

  static const section = TextStyle(
    fontFamily: VellumFonts.utility,
    fontSize: 11,
    height: 1.2,
    letterSpacing: 1.6,
    color: VellumColors.sepia,
  );

  static const body = TextStyle(
    fontFamily: VellumFonts.body,
    fontSize: 16,
    height: 1.62,
    color: VellumColors.ink,
  );

  static const bodyStrong = TextStyle(
    fontFamily: VellumFonts.body,
    fontSize: 16,
    height: 1.62,
    fontWeight: FontWeight.w500,
    color: VellumColors.ink,
  );

  static const small = TextStyle(
    fontFamily: VellumFonts.body,
    fontSize: 14,
    height: 1.55,
    color: VellumColors.ink,
  );

  static const marginal = TextStyle(
    fontFamily: VellumFonts.display,
    fontSize: 13,
    height: 1.6,
    fontStyle: FontStyle.italic,
    color: VellumColors.sepia,
  );

  static const data = TextStyle(
    fontFamily: VellumFonts.utility,
    fontSize: 13,
    height: 1.3,
    letterSpacing: 0.8,
    color: VellumColors.ink,
  );

  static const dice = TextStyle(
    fontFamily: VellumFonts.display,
    fontSize: 44,
    height: 1.0,
    color: VellumColors.ink,
  );
}
