import 'package:flutter/material.dart';
import '../core/matte_theme.dart';
import 'main_navigation.dart';

class UsernameScreen extends StatefulWidget {
  const UsernameScreen({super.key});

  @override
  State<UsernameScreen> createState() => _UsernameScreenState();
}

class _UsernameScreenState extends State<UsernameScreen> {
  final TextEditingController _usernameController = TextEditingController();
  bool _isAvailable = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbifonMatteTheme.backgroundDark,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close, color: OrbifonMatteTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Image.network(
          'https://via.placeholder.com/30',
          color: OrbifonMatteTheme.accentPurple,
          height: 25,
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "What should we call you?",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: OrbifonMatteTheme.textPrimary),
            ),
            const SizedBox(height: 10),
            const Text(
              "Your @username is unique. You can always change it later.",
              style: TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 16),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _usernameController,
              autofocus: true,
              style: const TextStyle(color: OrbifonMatteTheme.accentPurple, fontSize: 20, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixText: "@ ",
                prefixStyle: const TextStyle(color: OrbifonMatteTheme.textSecondary, fontSize: 20),
                hintText: "username",
                hintStyle: TextStyle(color: OrbifonMatteTheme.textSecondary.withOpacity(0.5)),
                suffixIcon: _isAvailable ? const Icon(Icons.check_circle, color: Colors.green) : null,
                enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.borderDark)),
                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: OrbifonMatteTheme.accentPurple)),
              ),
              onChanged: (val) {
                setState(() {
                  _isAvailable = val.length > 3; // Mock availability check
                });
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isAvailable
                    ? () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => const MainNavigation()),
                          (route) => false,
                        );
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: OrbifonMatteTheme.textPrimary,
                  foregroundColor: OrbifonMatteTheme.backgroundDark,
                  disabledBackgroundColor: OrbifonMatteTheme.textPrimary.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                child: const Text("Done", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
