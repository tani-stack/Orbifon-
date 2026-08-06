import 'package:flutter/material.dart';
import '../core/matte_theme.dart';

class PremiumProfileScreen extends StatelessWidget {
  const PremiumProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ORBIFON"),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 50,
              backgroundImage: NetworkImage('https://via.placeholder.com/150'),
            ),
            const SizedBox(height: 16),
            const Text(
              "Arjun Mehta",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
            ),
            const Text(
              "@arjunm_24",
              style: TextStyle(color: OrbifonMatteTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2616),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF4D4226)),
              ),
              child: const Text(
                "Verified Student",
                style: TextStyle(color: Color(0xFFD4AF37), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStat("1,248", "Followers"),
                _buildStat("56", "Posts"),
                _buildStat("IIT Delhi", "Campus"),
              ],
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: OrbifonMatteTheme.accentPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text("Message"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: OrbifonMatteTheme.borderDark),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text("Follow"),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const Divider(color: OrbifonMatteTheme.borderDark),
            // Add more sections like About, Experience etc.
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
