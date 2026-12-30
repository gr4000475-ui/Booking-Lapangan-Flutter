// Fungsi hash password (SHA-256). Di versi Supabase, hashing sebenarnya dilakukan oleh Supabase Auth.

import 'dart:convert';
import 'package:crypto/crypto.dart';

String hashPassword(String password) =>
    sha256.convert(utf8.encode(password)).toString();
