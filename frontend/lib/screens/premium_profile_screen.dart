import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/matte_theme.dart';

class PremiumProfileScreen extends StatefulWidget {
  const PremiumProfileScreen({super.key});

  @override
  State<PremiumProfileScreen> createState() => _PremiumProfileScreenState();
}

class _PremiumProfileScreenState extends State<PremiumProfileScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  Map<String, dynamic>? _profile;

  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _campusNameController = TextEditingController();
  final _bioController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final res = await supabase
          .from('profiles')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (res != null) {
        setState(() {
          _profile = res;
          _usernameController.text = res['username'] ?? '';
          _fullNameController.text = res['full_name'] ?? '';
          _campusNameController.text = res['campus_name'] ?? '';
          _bioController.text = res['bio'] ?? '';
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error fetching profile: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      await supabase.from('profiles').update({
        'username': _usernameController.text.trim(),
        'full_name': _fullNameController.text.trim(),
        'campus_name': _campusNameController.text.trim(),
        'bio': _bioController.text.trim(),
      }).eq('user_id', userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
        );
        _fetchProfile();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showEditModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: OrbifonMatteTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Student Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _usernameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Username', labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _fullNameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Full Name', labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _campusNameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Campus Name', labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bioController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Bio', labelStyle: TextStyle(color: OrbifonMatteTheme.textSecondary)),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _updateProfile();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbifonMatteTheme.accentPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save Changes'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showHonorCode() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: OrbifonMatteTheme.surfaceDark,
        title: const Text('Student Republic Honor Code', style: TextStyle(color: Colors.white)),
        content: const Text(
          '1. Zero Algorithmic Manipulation: Strict chronological feed.\n2. Academic Integrity: AI Guardian blocks exam leaks and paid homework scams.\n3. Mutual Respect: Zero toxicity.',
          style: TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: OrbifonMatteTheme.accentPurple)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        body: Center(child: CircularProgressIndicator(color: OrbifonMatteTheme.accentPurple)),
      );
    }

    final username = _profile?['username'] ?? 'student';
    final fullName = _profile?['full_name'] ?? 'Student Republic';
    final campusName = _profile?['campus_name'] ?? 'Global Campus';
    final bio = _profile?['bio'] ?? 'Elite student researcher & builder.';

    return Scaffold(
      backgroundColor: OrbifonMatteTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: OrbifonMatteTheme.backgroundDark,
        title: const Text("ORBIFON PROFILE", style: TextStyle(color: OrbifonMatteTheme.textPrimary, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.verified_user_outlined, color: OrbifonMatteTheme.accentPurple),
            onPressed: _showHonorCode,
            tooltip: 'Honor Code',
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: OrbifonMatteTheme.textSecondary),
            onPressed: _showEditModal,
            tooltip: 'Edit Profile',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 50,
              backgroundColor: OrbifonMatteTheme.borderDark,
              child: Icon(Icons.person, size: 50, color: OrbifonMatteTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            Text(
              fullName,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
            ),
            Text(
              "@$username",
              style: const TextStyle(color: OrbifonMatteTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              campusName,
              style: const TextStyle(color: OrbifonMatteTheme.accentPurple, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                bio,
                textAlign: TextAlign.center,
                style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 14),
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStat("1,248", "Followers"),
                _buildStat("56", "Posts"),
                _buildStat("Active", "Status"),
              ],
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _showEditModal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: OrbifonMatteTheme.accentPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text("Edit Profile & Bio"),
                ),
              ),
            ),
            const SizedBox(height: 40),
            const Divider(color: OrbifonMatteTheme.borderDark),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary)),
        Text(label, style: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 12)),
      ],
    );
  }
}
