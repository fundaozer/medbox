import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_database/ui/firebase_animated_list.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseDatabase.instance.databaseURL = "https://medbox-63eb6-default-rtdb.europe-west1.firebasedatabase.app/";
  runApp(const MedBoxApp());
}

class MedBoxApp extends StatelessWidget {
  const MedBoxApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primaryColor: const Color(0xFFC02A2A), useMaterial3: true),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final List<Widget> _pages = [const HomePage(), const MedicationsPage(), const FamilyPage(), const ProfilePage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFFC02A2A),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.medication), label: 'İlaçlar'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Yakınlar'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// --- ANA SAYFA ---
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  DateTimeRange? selectedDateRange;
  int dozSayisi = 1;
  List<TimeOfDay> alarmSaatleri = [TimeOfDay.now()];
  
  // Veri kaybını önlemek için Controller'lar
  final adCtrl = TextEditingController();
  final stokCtrl = TextEditingController();

  void ilacKaydet(String bolmeKey) {
    DatabaseReference ref = FirebaseDatabase.instance.ref("MedBox/bolmeler/$bolmeKey");
    ref.update({
      "ilac_adi": adCtrl.text,
      "stok_sayisi": int.parse(stokCtrl.text),
      "tarih_araligi": "${selectedDateRange?.start.day}/${selectedDateRange?.start.month} - ${selectedDateRange?.end.day}/${selectedDateRange?.end.month}",
      "doz_sayisi": dozSayisi,
      "saatler": alarmSaatleri.map((t) => t.format(context)).toList(),
      "status": 0,
    }).then((_) => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Başarıyla Kaydedildi!"))));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("MedBox"), backgroundColor: const Color(0xFFC02A2A), foregroundColor: Colors.white),
      body: Column(
        children: [
          const SizedBox(height: 10),
          const Text("Doğru zaman, akıllı takip, sağlığı yerinde.", style: TextStyle(fontStyle: FontStyle.italic)),
          
          // BİLDİRİM PANELİ (Bölme Seçimi Altında Değil, Hemen Üstünde Panel Olarak)
          StreamBuilder(
            stream: FirebaseDatabase.instance.ref("MedBox/bildirim").onValue,
            builder: (context, snapshot) {
              String msg = "Sistem Aktif: İlaç Saati Bekleniyor...";
              if (snapshot.hasData && snapshot.data!.snapshot.value != null) msg = snapshot.data!.snapshot.value.toString();
              return Container(
                margin: const EdgeInsets.all(15),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red)),
                child: Row(children: [const Icon(Icons.notifications_active, color: Colors.red), const SizedBox(width: 10), Expanded(child: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)))]),
              );
            },
          ),
          
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              children: [
                _bolmeKarti("1. BÖLME", "bolme1"),
                _bolmeKarti("2. BÖLME", "bolme2"),
                _bolmeKarti("3. BÖLME", "bolme3"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bolmeKarti(String baslik, String key) {
    return Card(
      child: ExpansionTile(
        title: Text(baslik, style: const TextStyle(fontWeight: FontWeight.bold)),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                TextField(controller: adCtrl, decoration: const InputDecoration(labelText: "İlaç Adı")),
                TextField(controller: stokCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Toplam İlaç Sayısı")),
                ListTile(
                  title: const Text("Tarih Aralığı Seç"),
                  subtitle: Text(selectedDateRange == null ? "Seçilmedi" : "Seçildi"),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final r = await showDateRangePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2030));
                    if (r != null) setState(() => selectedDateRange = r);
                  },
                ),
                DropdownButton<int>(
                  value: dozSayisi,
                  items: [1, 2, 3, 4].map((i) => DropdownMenuItem(value: i, child: Text("Günde $i Doz"))).toList(),
                  onChanged: (v) => setState(() {
                    dozSayisi = v!;
                    alarmSaatleri = List.generate(dozSayisi, (i) => TimeOfDay.now());
                  }),
                ),
                ...List.generate(dozSayisi, (i) => ListTile(
                  title: Text("${i + 1}. Doz Saati: ${alarmSaatleri[i].format(context)}"),
                  onTap: () async {
                    final t = await showTimePicker(context: context, initialTime: alarmSaatleri[i]);
                    if (t != null) setState(() => alarmSaatleri[i] = t);
                  },
                )),
                ElevatedButton(onPressed: () => ilacKaydet(key), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC02A2A), foregroundColor: Colors.white), child: const Text("KAYDET")),
              ],
            ),
          )
        ],
      ),
    );
  }
}

// --- YAKINLAR SAYFASI (Kişi Kendi Ekleyebilir) ---
class FamilyPage extends StatefulWidget {
  const FamilyPage({super.key});
  @override
  State<FamilyPage> createState() => _FamilyPageState();
}

class _FamilyPageState extends State<FamilyPage> {
  final adCtrl = TextEditingController();
  final telCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yakın Bilgisi"), backgroundColor: const Color(0xFFC02A2A), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: adCtrl, decoration: const InputDecoration(labelText: "Yakınınızın Adı")),
            TextField(controller: telCtrl, decoration: const InputDecoration(labelText: "Telefon Numarası")),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                FirebaseDatabase.instance.ref("MedBox/yakinlar").push().set({"ad": adCtrl.text, "tel": telCtrl.text});
              },
              child: const Text("YAKIN EKLE"),
            ),
            const Divider(),
            Expanded(
              child: FirebaseAnimatedList(
                query: FirebaseDatabase.instance.ref("MedBox/yakinlar"),
                itemBuilder: (context, snapshot, animation, index) {
                  Map data = snapshot.value as Map;
                  return ListTile(title: Text(data['ad']), subtitle: Text(data['tel']), trailing: const Icon(Icons.phone, color: Colors.green));
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}

// --- PROFİL SAYFASI (Kişi Kendi Düzenleyebilir) ---
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final adCtrl = TextEditingController();
  final yasCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profilim"), backgroundColor: const Color(0xFFC02A2A), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(radius: 50, child: Icon(Icons.person, size: 50)),
            TextField(controller: adCtrl, decoration: const InputDecoration(labelText: "Ad Soyad")),
            TextField(controller: yasCtrl, decoration: const InputDecoration(labelText: "Yaş")),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                FirebaseDatabase.instance.ref("MedBox/profil").set({"ad": adCtrl.text, "yas": yasCtrl.text});
              },
              child: const Text("BİLGİLERİ GÜNCELLE"),
            )
          ],
        ),
      ),
    );
  }
}

// İlaçlar Listesi Sayfası
class MedicationsPage extends StatelessWidget {
  const MedicationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("İlaçlarınız"), backgroundColor: const Color(0xFFC02A2A), foregroundColor: Colors.white),
      body: FirebaseAnimatedList(
        query: FirebaseDatabase.instance.ref("MedBox/bolmeler"),
        itemBuilder: (context, snapshot, animation, index) {
          Map data = snapshot.value as Map;
          return Card(child: ListTile(title: Text(data['ilac_adi']), subtitle: Text("Stok: ${data['stok_sayisi']} | Doz: ${data['doz_sayisi']}")));
        },
      ),
    );
  }
}