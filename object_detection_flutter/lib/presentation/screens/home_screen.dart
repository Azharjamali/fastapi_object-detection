import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Object Detection'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HomeTile(
            icon: Icons.videocam,
            title: 'Live Detection',
            subtitle: 'Real-time camera detection via WebSocket',
            onTap: () => context.push('/live'),
          ),
          _HomeTile(
            icon: Icons.photo_library,
            title: 'Gallery Detection',
            subtitle: 'Upload an image for detection',
            onTap: () => context.push('/gallery'),
          ),
          _HomeTile(
            icon: Icons.history,
            title: 'History',
            subtitle: 'View past detection logs',
            onTap: () => context.push('/history'),
          ),
          _HomeTile(
            icon: Icons.model_training,
            title: 'Models',
            subtitle: 'Switch YOLO models',
            onTap: () => context.push('/models'),
          ),
        ],
      ),
    );
  }
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
