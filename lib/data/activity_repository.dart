import 'package:cross_file/cross_file.dart'; // <--- UPDATED IMPORT
import '../models/activity_model.dart';
import '../data/api_service.dart';
import '../utils/storage_service.dart';

class ActivityRepository {
  final ApiService _apiService = ApiService();

  Future<List<ActivityModel>> fetchActivities() async {
    try {
      final remoteActivities = await _apiService.getActivities();
      // Keep only recent 5 for offline cache
      await StorageService.saveRecent(remoteActivities.take(5).toList());
      return remoteActivities;
    } catch (e) {
      // If API fails (offline), load from cache
      return await StorageService.getRecent();
    }
  }

  Future<ActivityModel> addActivity({
    required double latitude,
    required double longitude,
    required DateTime timestamp,
    XFile? imageFile, // <--- UPDATED TYPE to XFile
  }) async {
    // Pass the XFile directly to ApiService
    final createdActivity = await _apiService.createActivity(
      latitude: latitude,
      longitude: longitude,
      timestamp: timestamp,
      imageFile: imageFile,
    );

    // Update local cache immediately
    final cached = await StorageService.getRecent();
    cached.insert(0, createdActivity);
    if (cached.length > 5) cached.removeLast();
    await StorageService.saveRecent(cached);

    return createdActivity;
  }

  Future<void> deleteActivity(int id) async {
    await _apiService.deleteActivity(id);

    // Remove from local cache if it exists there
    final cached = await StorageService.getRecent();
    final updatedCache = cached.where((activity) => activity.id != id).toList();
    await StorageService.saveRecent(updatedCache);
  }
}