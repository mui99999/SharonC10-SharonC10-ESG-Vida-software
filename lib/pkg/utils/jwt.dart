// Replace the content of your package:ESGVida/pkg/utils/jwt.dart with THIS:
//
import 'dart:convert'; // Make sure you have this

bool isTokenExpired(String token) {
  print('--- DEBUG: isTokenExpired called with token: "$token" ---');

  if (token.isEmpty) {
    print("isTokenExpired: Token is empty.");
    return true; // Treat empty token as expired/invalid
  }

  final parts = token.split('.');
  if (parts.length != 3) {
    print("isTokenExpired: Token does not have 3 parts. Number of parts: ${parts.length}. Token: $token");
    return true; // Treat invalid JWT structure as expired/invalid
  }

  print("isTokenExpired: JWT Parts: $parts");
  String payloadBase64 = parts[1];
  print("isTokenExpired: Raw payloadBase64: '$payloadBase64'");
  print("isTokenExpired: Raw payloadBase64 length: ${payloadBase64.length}");

  // Attempt to normalize Base64URL to standard Base64 (add padding if missing)
  // This is crucial for some decoders if padding was stripped.
  if (payloadBase64.length % 4 == 2) {
    payloadBase64 += '==';
    print("isTokenExpired: Added '==' padding. New payloadBase64: '$payloadBase64'");
  } else if (payloadBase64.length % 4 == 3) {
    payloadBase64 += '=';
    print("isTokenExpired: Added '=' padding. New payloadBase64: '$payloadBase64'");
  } else {
    print("isTokenExpired: No padding needed for payloadBase64.");
  }
  print("isTokenExpired: Padded payloadBase64 length: ${payloadBase64.length}");

  try {
    print("isTokenExpired: Attempting base64Decode on: '$payloadBase64'");
    final List<int> decodedPayloadBytes = base64Decode(payloadBase64); // This is where FormatException can occur
    print("isTokenExpired: base64Decode successful. Decoded bytes length: ${decodedPayloadBytes.length}");

    final String decodedPayloadString = utf8.decode(decodedPayloadBytes);
    print("isTokenExpired: utf8.decode successful. Decoded payload string: '$decodedPayloadString'");

    final Map<String, dynamic> claims = json.decode(decodedPayloadString);
    print("isTokenExpired: json.decode successful. Claims: $claims");

    final dynamic expValue = claims['exp'];
    print("isTokenExpired: 'exp' claim value: $expValue, type: ${expValue.runtimeType}");

    if (expValue == null) {
      print("isTokenExpired: No 'exp' claim in token.");
      return false; // Or true, depending on desired behavior for missing expiry
    }

    if (expValue is! int) {
      print("isTokenExpired: 'exp' claim is not an integer. Value: $expValue");
      return true; // Invalid type for expiry
    }

    final int expiryTimestamp = expValue; // Cast is safe due to the check above
    final dateTimeExpiry = DateTime.fromMillisecondsSinceEpoch(expiryTimestamp * 1000);
    final dateTimeNow = DateTime.now();
    bool isExpired = dateTimeExpiry.isBefore(dateTimeNow);

    print("isTokenExpired: Expiry DateTime: $dateTimeExpiry, Current DateTime: $dateTimeNow, Is Expired: $isExpired");
    return isExpired;

  } catch (e, stackTrace) { // Catch the exception and the stack trace
    print("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
    print("isTokenExpired: CRITICAL ERROR decoding or processing token payload.");
    print("Error: $e");
    print("Problematic payloadBase64 before decode attempt: '$payloadBase64'");
    print("Original Token: '$token'");
    print("Stack Trace: $stackTrace"); // Print the stack trace for the caught error
    print("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
    return true; // Treat as expired if any error occurs
  }
}
