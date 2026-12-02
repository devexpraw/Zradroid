
import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.text('app_name')),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.text('dashboard'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 18),
            _buildMapCard(),
            const SizedBox(height: 20),
            Text(
              lang.text('devices'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _buildDeviceCard(),
            const SizedBox(height: 20),
            Text(
              'Features',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _buildFeatureGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildMapCard() {
    return Container(
      height: 210,
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.cyan.withValues(alpha: 0.25),
        ),
      ),
      child: Stack(
        children: [
          const Center(
            child: Icon(
              Icons.map_outlined,
              size: 58,
              color: AppTheme.cyan,
            ),
          ),
          Positioned(
            top: 12,
            left: 14,
            child: Text(
              'Live Location',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              onPressed: () {},
              icon: const Icon(
                Icons.refresh,
                color: AppTheme.cyan,
              ),
            ),
          ),
          const Positioned(
            bottom: 14,
            left: 14,
            child: Text(
              'Map will appear here',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.phone_android,
            color: AppTheme.cyan,
            size: 32,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No device connected',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 5),
                Text(
                  'Connect a device to get started',
                  style: TextStyle(color: Colors.white60),
                ),
              ],
            ),
          ),
          Icon(Icons.circle, color: Colors.grey, size: 10),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid() {
    final features = [
      ('Remote Camera', Icons.camera_alt_outlined),
      ('Sound Around', Icons.mic_none),
      ('Live Screen', Icons.screen_share_outlined),
      ('Typed Text', Icons.keyboard_alt_outlined),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemBuilder: (context, index) {
        final feature = features[index];

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.purple.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(feature.$2, color: AppTheme.cyan, size: 28),
              const SizedBox(height: 10),
              Text(
                feature.$1,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
