import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:gal/gal.dart';
import 'package:dio/dio.dart';

class InstagramService {
  /// Fetches the clean MP4 URL from an Instagram Reel/Post URL
  Future<String?> fetchInstagramContent(String url) async {
    try {
      // 1. Validate and extract shortcode
      final RegExp urlRegex = RegExp(
        r'https?:\/\/(?:www\.)?instagram\.com\/(?:reels|reel|p)\/([A-Za-z0-9_-]+)',
        caseSensitive: false,
      );
      final match = urlRegex.firstMatch(url.trim());
      if (match == null) {
        debugPrint('Invalid Instagram URL');
        return null;
      }
      final String shortcode = match.group(1)!;
      debugPrint('Extracted Shortcode: $shortcode');

      // 2. Fetch the page content
      // Often both normal and __a=1 urls might contain the video_versions
      final String fetchUrl = 'https://www.instagram.com/reel/$shortcode/';
      final response = await http.get(
        Uri.parse(fetchUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36',
        },
      );

      if (response.statusCode != 200) {
        debugPrint('Failed to fetch page: ${response.statusCode}');
        return null;
      }

      final String html = response.body;

      // 3. User's exact regex logic
      // Find video_versions JSON in page source
      final videoRegex = RegExp(r'"video_versions":\s*\[([^\]]+)\]');
      final videoMatch = videoRegex.firstMatch(html);
      
      if (videoMatch == null) {
        debugPrint('Could not find video_versions in HTML');
        return null;
      }

      // Extract first video URL from array
      final RegExp mp4UrlRegex = RegExp(r'"url":"([^"]+\.mp4[^"]*)"');
      final urlMatch = mp4UrlRegex.firstMatch(videoMatch.group(1)!);
      
      if (urlMatch == null) {
        debugPrint('Could not extract mp4 url from video_versions');
        return null;
      }

      String rawUrl = urlMatch.group(1)!;
      debugPrint('Found Raw URL: $rawUrl');

      // 4. Clean escaped URL
      String cleanUrl = _decodeInstagramUrl(rawUrl);
      debugPrint('Cleaned URL: $cleanUrl');
      
      return cleanUrl;
    } catch (e) {
      debugPrint('Scraping Error: $e');
      return null;
    }
  }

  /// Downloads the media using Dio
  Future<bool> downloadMedia(String url, {required Function(double) onProgress}) async {
    try {
      final status = await Permission.storage.request();
      if (!status.isGranted && !await Permission.manageExternalStorage.isGranted) {
        debugPrint('Permission missing');
      }

      final tempDir = await getTemporaryDirectory();
      final String filepath = '${tempDir.path}/insta_reel_${DateTime.now().millisecondsSinceEpoch}.mp4';

      final Dio dio = Dio();
      await dio.download(
        url,
        filepath,
        onReceiveProgress: (received, total) {
          if (total != -1) onProgress(received / total);
        },
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36',
          },
        ),
      );

      await Gal.putVideo(filepath, album: 'StatusFlow Instagram');
      
      final File file = File(filepath);
      if (await file.exists()) await file.delete();
      
      return true;
    } catch (e) {
      debugPrint('Download error: $e');
      return false;
    }
  }

  /// Helper to decode Instagram's escaped URLs
  String _decodeInstagramUrl(String encodedUrl) {
    return encodedUrl
        .replaceAll(r'\/', '/')        // \/ -> /
        .replaceAll(r'\\/', '/')       // \\/ -> / (double-escaped case)
        .replaceAll(r'\u0026', '&')     // \u0026 -> &
        .replaceAll('&amp;', '&')       // &amp; -> &
        .replaceAll(r'\u0025', '%');    // \u0025 -> %
  }

  @Deprecated('Use fetchInstagramContent instead')
  Future<String?> getVideoUrl(String url) async => fetchInstagramContent(url);
}
