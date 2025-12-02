import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // Needed for kIsWeb
import 'package:cross_file/cross_file.dart'; // Use XFile instead of dart:io File
import '../models/activity_model.dart';

class ApiService {
  // 1. DYNAMIC URL: Detects if running on Web or Android
  static String get _baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api'; // For Chrome/Web
    } else {
      return 'http://10.0.2.2:3000/api'; // For Android Emulator
    }
  }

  Future<List<ActivityModel>> getActivities() async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/activities'));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => ActivityModel.fromJson(json)).toList();
      } else {
        throw Exception('Server returned ${response.statusCode}');
      }
    } catch (e) {
      print("Error fetching activities: $e");
      // Return empty list so app doesn't crash if server is down
      return [];
    }
  }

  // 2. CHANGED 'File' to 'XFile' for Web compatibility
  Future<ActivityModel> createActivity({
    required double latitude,
    required double longitude,
    required DateTime timestamp,
    XFile? imageFile,
  }) async {
    final uri = Uri.parse('$_baseUrl/activities');
    final request = http.MultipartRequest('POST', uri);

    request.fields['latitude'] = latitude.toString();
    request.fields['longitude'] = longitude.toString();
    request.fields['timestamp'] = timestamp.toIso8601String();

    if (imageFile != null) {
      // 3. WEB IMAGE HANDLING
      if (kIsWeb) {
        // On Web, we must read bytes, we cannot use 'path'
        final bytes = await imageFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: imageFile.name,
        ));
      } else {
        // On Mobile, path works fine
        request.files.add(await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ));
      }
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 201) {
      return ActivityModel.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to create activity: ${response.body}');
  }

  Future<void> deleteActivity(int id) async {
    final response = await http.delete(Uri.parse('$_baseUrl/activities/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete activity');
    }
  }
}