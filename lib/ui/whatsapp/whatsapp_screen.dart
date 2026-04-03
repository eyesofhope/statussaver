import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/status_provider.dart';
import '../../providers/settings_provider.dart';
import '../../models/status_item.dart';
import '../preview/image_preview.dart';
import '../preview/video_preview.dart';
import 'dart:io';
import 'dart:typed_data';

class WhatsAppStatusScreen extends StatefulWidget {
  const WhatsAppStatusScreen({super.key});

  @override
  State<WhatsAppStatusScreen> createState() => _WhatsAppStatusScreenState();
}

class _WhatsAppStatusScreenState extends State<WhatsAppStatusScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('StatusFlow', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<StatusProvider>().fetchAllStatuses();
            },
          ),
          Consumer<SettingsProvider>(
            builder: (context, settings, _) {
              final isDark = settings.themeMode == ThemeMode.dark || 
                            (settings.themeMode == ThemeMode.system && 
                             MediaQuery.of(context).platformBrightness == Brightness.dark);
              return IconButton(
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                onPressed: () {
                  settings.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
                },
              );
            },
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'All Recent'),
            Tab(text: 'Images'),
            Tab(text: 'Videos'),
            Tab(text: 'Saved'),
          ],
        ),
      ),
      body: Consumer<StatusProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!provider.hasPermission) {
            return _buildPermissionRequest(context, provider);
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildGrid(provider.recentStatuses),
              _buildGrid(provider.recentStatuses.where((e) => !e.isVideo).toList()),
              _buildGrid(provider.recentStatuses.where((e) => e.isVideo).toList()),
              _buildGrid(provider.savedStatuses),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPermissionRequest(BuildContext context, StatusProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 80, color: Theme.of(context).disabledColor),
            const SizedBox(height: 24),
            Text(
              'Permissions Required',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'StatusFlow needs access to the WhatsApp Status folder to display recent statuses securely.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => provider.requestPermission(),
              icon: const Icon(Icons.folder_shared),
              label: const Text('Grant Access'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            if (provider.errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                provider.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              )
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(List<StatusItem> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Theme.of(context).disabledColor),
            const SizedBox(height: 16),
            const Text('No statuses found.'),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 0.8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => item.isVideo
                      ? VideoPreviewScreen(item: item)
                      : ImagePreviewScreen(item: item),
                ),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!item.isVideo)
                  FutureBuilder<Uint8List?>(
                    future: item.localPath != null
                        ? File(item.localPath!).readAsBytes()
                        : Future.value(null),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasData && snapshot.data != null) {
                        return Image.memory(snapshot.data!, fit: BoxFit.cover);
                      }
                      return Container(color: Colors.grey[300]);
                    },
                  ),
                if (item.isVideo)
                  Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Icon(Icons.play_circle_fill, size: 48, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
