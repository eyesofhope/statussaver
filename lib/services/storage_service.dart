import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:saf/saf.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import '../core/constants.dart';
import '../models/status_item.dart';

class StorageService {
  // Use the path from constants but unescape it as Saf package often expects standard path strings
  // but it seems the constants are URI-encoded. Let's use the standard one.
  final Saf _saf = Saf(AppConstants.whatsappStatusesPath.replaceAll('%2F', '/'));
  
  // App private directory for state management
  Future<Directory> get _internalSavedDir async {
    final docsDir = await getApplicationDocumentsDirectory();
    final savedDir = Directory('${docsDir.path}/${AppConstants.savedDirectoryName}');
    if (!await savedDir.exists()) {
      await savedDir.create(recursive: true);
    }
    return savedDir;
  }

  // Request Access to WhatsApp Status folder via SAF
  Future<bool> requestWhatsappAccess() async {
    try {
      final isGranted = await _saf.getDirectoryPermission(isDynamic: false);
      return isGranted ?? false;
    } catch (e) {
      debugPrint("Error requesting SAF permission: $e");
      return false;
    }
  }

  // Check if we have active SAF permission
  Future<bool> hasWhatsappAccess() async {
    try {
      final persistedDirs = await Saf.getPersistedPermissionDirectories();
      if (persistedDirs == null || persistedDirs.isEmpty) return false;
      
      final targetPath = AppConstants.whatsappStatusesPath.replaceAll('%2F', '/');
      return persistedDirs.any((path) => path.contains(targetPath));
    } catch (e) {
      debugPrint("Error checking SAF access: $e");
      return false;
    }
  }

  // Fetch recent statuses using SAF
  Future<List<StatusItem>> getRecentStatuses() async {
    if (!await hasWhatsappAccess()) return [];

    try {
      final isSynced = await _saf.sync();
      if (isSynced != true) {
        debugPrint("Failed to sync SAF directory");
      }

      final cachedPaths = await _saf.getCachedFilesPath();
      if (cachedPaths == null) return [];

      final items = cachedPaths
          .where((path) {
            final name = path.toLowerCase();
            return name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png') || name.endsWith('.mp4');
          })
          .map((path) => StatusItem.fromCachedPath(path))
          .toList();
      
      items.sort((a, b) => b.lastModified.compareTo(a.lastModified));
      return items;
      
    } catch (e) {
      debugPrint("Error fetching statuses: $e");
      return [];
    }
  }

  // Fetch saved statuses from internal app storage
  Future<List<StatusItem>> getSavedStatuses() async {
    try {
      final dir = await _internalSavedDir;
      final files = dir.listSync()
        .whereType<File>()
        .where((file) {
          final name = file.path.toLowerCase();
          return name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png') || name.endsWith('.mp4');
        })
        .toList();
      
      final items = files.map((f) => StatusItem.fromFile(f)).toList();
      items.sort((a, b) => b.lastModified.compareTo(a.lastModified));
      return items;
    } catch (e) {
      debugPrint("Error fetching saved statuses: $e");
      return [];
    }
  }

  // Save a status to external gallery using gal package
  Future<bool> saveToGallery(StatusItem item) async {
    try {
      if (item.localPath == null) return false;
      
      final file = File(item.localPath!);
      if (!await file.exists()) return false;

      // Use Gal for direct gallery saving
      if (item.isVideo) {
        await Gal.putVideo(item.localPath!, album: AppConstants.savedDirectoryName);
      } else {
        await Gal.putImage(item.localPath!, album: AppConstants.savedDirectoryName);
      }
      
      // Also save a copy internally for state management if not already saved
      final internalDir = await _internalSavedDir;
      final internalSavePath = '${internalDir.path}/${item.name}';
      final internalFile = File(internalSavePath);
      
      if (!await internalFile.exists()) {
        await file.copy(internalSavePath);
      }
      
      return true;
    } catch (e) {
      debugPrint("Error saving to gallery: $e");
      return false;
    }
  }

  // Save a status safely (old method name for backward compatibility)
  Future<String?> saveStatus(StatusItem item) async {
    final success = await saveToGallery(item);
    if (success) {
      final dir = await _internalSavedDir;
      return '${dir.path}/${item.name}';
    }
    return null;
  }

  // Sharing functionality implemented using share_plus
  Future<void> shareStatus(StatusItem item) async {
    try {
      if (item.localPath != null) {
        final file = XFile(
          item.localPath!,
          mimeType: item.isVideo ? 'video/mp4' : 'image/jpeg',
        );
        await Share.shareXFiles([file], text: 'Shared via StatusFlow');
      }
    } catch (e) {
      debugPrint("Error sharing status: $e");
    }
  }

  // Delete a saved status
  Future<bool> deleteStatus(StatusItem item) async {
    if (!item.isSaved || item.localPath == null) return false;
    
    try {
      final file = File(item.localPath!);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint("Error deleting status: $e");
      return false;
    }
  }
}
