import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'pos_screen.dart';
import 'transaction_list_screen.dart';

class PosHubScreen extends StatefulWidget {
  const PosHubScreen({super.key});

  @override
  State<PosHubScreen> createState() => _PosHubScreenState();
}

class _PosHubScreenState extends State<PosHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.primaryColor,
            labelColor: Colors.white,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: const [
              Tab(text: 'Kasir'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              PosScreen(embedInHub: true),
              TransactionListScreen(embedInHub: true),
            ],
          ),
        ),
      ],
    );
  }
}
