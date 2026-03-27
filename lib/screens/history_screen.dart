import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _selectedTab = 1; // 0: Heure, 1: Jour, 2: Semaine, 3: Mois
  
  Widget _buildTopTab(String title, int index) {
    bool isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryYellow : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? AppTheme.textDark : AppTheme.textDark.withOpacity(0.6),
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.chevron_left, color: AppTheme.textDark),
              Row(
                children: const [
                  Icon(Icons.calendar_month, color: AppTheme.primaryYellow, size: 20),
                  SizedBox(width: 8),
                  Text('Octobre 2023', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark)),
                ],
              ),
              const Icon(Icons.chevron_right, color: AppTheme.textDark),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: ['LU', 'MA', 'ME', 'JE', 'VE', 'SA', 'DI']
                .map((day) => Expanded(
                      child: Center(
                        child: Text(day, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.4))),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          _buildCalendarRow(['28', '29', '30', '1', '2', '3', '4'], isPrevMonth: true),
          const SizedBox(height: 12),
          _buildCalendarRow(['5', '6', '7', '8', '9', '10', '11'], selectedIndex: 0),
        ],
      ),
    );
  }

  Widget _buildCalendarRow(List<String> days, {bool isPrevMonth = false, int selectedIndex = -1}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(days.length, (index) {
        bool isSelected = index == selectedIndex;
        bool isGreyed = isPrevMonth && index < 3; // Mocking prev month days
        
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryYellow : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                days[index],
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                  color: isSelected ? AppTheme.textDark : (isGreyed ? AppTheme.textDark.withOpacity(0.2) : AppTheme.textDark),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSummaryCard(IconData icon, String title, String value, String change) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppTheme.primaryYellow),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.6))),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.trending_up, color: AppTheme.accentGreen, size: 12),
              const SizedBox(width: 4),
              Text(change, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.accentGreen)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDataRow(String time, String prod, String temp, Color statusColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(time, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textDark))),
          Expanded(flex: 2, child: Text(prod, style: TextStyle(color: AppTheme.textDark.withOpacity(0.8)))),
          Expanded(flex: 2, child: Text(temp, style: TextStyle(color: AppTheme.textDark.withOpacity(0.8)))),
          Expanded(
            flex: 1, 
            child: Align(
              alignment: Alignment.center,
              child: Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
            )
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: AppTheme.backgroundLight,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppTheme.primaryYellow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                Icon(Icons.download, size: 16, color: AppTheme.textDark),
                SizedBox(width: 8),
                Text('Exporter', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
              ],
            ),
          )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // Top Segmented Control
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppTheme.accentYellowLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _buildTopTab('Heure', 0),
                _buildTopTab('Jour', 1),
                _buildTopTab('Semaine', 2),
                _buildTopTab('Mois', 3),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Calendar
          _buildCalendarCard(),
          const SizedBox(height: 24),
          
          // Summary Cards
          Row(
            children: [
              Expanded(child: _buildSummaryCard(Icons.flash_on, 'Total Produit', '145.2 kWh', '+12% vs. hier')),
              const SizedBox(width: 16),
              Expanded(child: _buildSummaryCard(Icons.wb_sunny_outlined, 'Irradiance', '850 W/m²', '+5% moy.')),
            ],
          ),
          const SizedBox(height: 32),
          
          // Details Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Détails des mesures', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF2F7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('30 mesures', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2D3748))),
              )
            ],
          ),
          const SizedBox(height: 16),
          
          // Data Table
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
              ],
            ),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(flex: 2, child: Text('HEURE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.4)))),
                      Expanded(flex: 2, child: Text('PROD.', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.4)))),
                      Expanded(flex: 2, child: Text('TEMP.', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.4)))),
                      Expanded(flex: 1, child: Align(alignment: Alignment.center, child: Text('ÉTAT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDark.withOpacity(0.4))))),
                    ],
                  ),
                ),
                // Rows
                _buildDataRow('14:00', '4.2 kWh', '28°C', const Color(0xFF38A169)), // Green
                _buildDataRow('13:00', '5.1 kWh', '29°C', const Color(0xFF38A169)),
                _buildDataRow('12:00', '5.8 kWh', '31°C', const Color(0xFF38A169)),
                _buildDataRow('11:00', '4.5 kWh', '26°C', const Color(0xFFD69E2E)), // Yellow warning
                _buildDataRow('10:00', '3.2 kWh', '24°C', const Color(0xFF38A169)),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () {},
              child: const Text('Charger plus de données', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryYellow)),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
