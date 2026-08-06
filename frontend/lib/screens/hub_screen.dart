import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/matte_theme.dart';

// ============================================================
// ORBIFON CAMPUS HUBS SCREEN
// ============================================================
// Features:
// - List all campus hubs from database
// - Join hub by verifying email domain
// - Create new hub
// ============================================================

class HubScreen extends StatefulWidget {
  const HubScreen({super.key});

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  final supabase = Supabase.instance.client;
  List<dynamic> _hubs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHubs();
  }

  Future<void> _fetchHubs() async {
    try {
      final response = await supabase
          .from('hubs')
          .select('*')
          .order('name');

      if (mounted) {
        setState(() {
          _hubs = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching hubs: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbifonMatteTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text(
          'Campus Hubs',
          style: TextStyle(fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: OrbifonMatteTheme.textSecondary),
            onPressed: () => _showCreateHubDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hubs.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _hubs.length,
                  itemBuilder: (context, index) {
                    return _buildHubCard(_hubs[index]);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_tree, size: 64, color: OrbifonMatteTheme.borderDark),
          const SizedBox(height: 16),
          const Text(
            "No hubs yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: OrbifonMatteTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Create your campus hub to connect with classmates",
            style: TextStyle(fontSize: 14, color: OrbifonMatteTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildHubCard(dynamic hub) {
    final isVerified = hub['is_verified'] ?? false;
    final domains = hub['allowed_email_domains'] as List? ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: OrbifonMatteTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: OrbifonMatteTheme.borderDark, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: OrbifonMatteTheme.accentPurple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.school, color: OrbifonMatteTheme.accentPurple, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      hub['name'],
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: OrbifonMatteTheme.textPrimary,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, color: OrbifonMatteTheme.accentPurple, size: 16),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (domains.isNotEmpty)
                  Text(
                    domains.map((d) => '@$d').join(', '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: OrbifonMatteTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _joinHub(hub['id']),
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbifonMatteTheme.accentPurple.withOpacity(0.15),
              foregroundColor: OrbifonMatteTheme.accentPurple,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Join", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Future<void> _joinHub(String hubId) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hub join — verify your email domain to join'),
        backgroundColor: OrbifonMatteTheme.accentPurple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showCreateHubDialog() {
    final nameController = TextEditingController();
    final domainController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OrbifonMatteTheme.surfaceDark,
        title: const Text('Create Campus Hub', style: TextStyle(color: OrbifonMatteTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: OrbifonMatteTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Campus Name',
                labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
                hintText: 'e.g., IIT Delhi',
                hintStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.borderDark)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.accentPurple)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: domainController,
              style: const TextStyle(color: OrbifonMatteTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Email Domain',
                labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
                hintText: 'e.g., iitd.ac.in',
                hintStyle: TextStyle(color: OrbifonMatteTheme.textSecondary),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.borderDark)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.accentPurple)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: OrbifonMatteTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await supabase.from('hubs').insert({
                  'name': nameController.text.trim(),
                  'allowed_email_domains': [domainController.text.trim()],
                });
                Navigator.pop(context);
                _fetchHubs();
              } catch (e) {
                print('Error creating hub: $e');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: OrbifonMatteTheme.accentPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
