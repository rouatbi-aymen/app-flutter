import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/theme_provider.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  final TextEditingController _ipController = TextEditingController(text: "192.168.1.100");
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Réglages'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          const Text('Connexion', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: TextField(
              controller: _ipController,
              decoration: InputDecoration(
                labelText: 'Adresse IP / Broker MQTT',
                labelStyle: TextStyle(color: AppTheme.textDark.withOpacity(0.5)),
                prefixIcon: const Icon(Icons.wifi, color: AppTheme.textDark),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Configuration Enregistrée')));
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text('Enregistrer les paramètres de connexion'),
          ),
          
          const SizedBox(height: 48),
          
          const Text('Alertes & Notifications', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
          const SizedBox(height: 16),
          
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: SwitchListTile(
              title: const Text('Activer les alertes intelligentes', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Recevez des alertes en cas de faible production PV ou d\'anomalies de température.', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
              value: _notificationsEnabled,
              activeColor: AppTheme.primaryYellow,
              onChanged: (val) {
                setState(() {
                  _notificationsEnabled = val;
                });
              },
            ),
          ),
          
          const SizedBox(height: 48),

          const Text('Apparence', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
          const SizedBox(height: 16),
          
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withOpacity(0.1)),
                ),
                child: SwitchListTile(
                  title: const Text('Mode Sombre', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Passer à une interface sombre.', style: TextStyle(fontSize: 12, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
                  value: themeProvider.isDarkMode,
                  activeColor: AppTheme.primaryYellow,
                  secondary: const Icon(Icons.dark_mode, color: AppTheme.primaryYellow),
                  onChanged: (val) {
                    themeProvider.toggleTheme();
                  },
                ),
              );
            },
          ),
          
          const SizedBox(height: 48),
          
          const Text('À propos', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.withOpacity(0.1)),
            ),
            child: const ListTile(
              leading: Icon(Icons.info, color: AppTheme.primaryYellow),
              title: Text('App PV Monitor', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
              subtitle: Text('Version 2.0.0', style: TextStyle(fontSize: 12)),
            ),
          ),
          
          const SizedBox(height: 48),
          
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Déconnexion', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}
