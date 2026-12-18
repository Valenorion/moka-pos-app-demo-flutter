import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/user_model.dart';
import '../models/transaksi_model.dart';
import '../data/menu_data.dart';
import '../services/auth_service.dart';
import '../services/transaksi_service.dart';
import '../theme/moka_motion.dart';
import '../widgets/product_image.dart';

class CheckoutColors {
  static const mochaDark = Color(0xFF2D1813);
  static const mocha = Color(0xFF48291F);
  static const mochaMuted = Color(0xFF846F67);
  static const pink = Color(0xFFF4A5B8);
  static const pinkLight = Color(0xFFFFF0F4);
  static const pinkMid = Color(0xFFE88DA3);
  static const cream = Color(0xFFFAF7F5);
  static const white = Color(0xFFFFFFFF);
  static const line = Color(0xFFEADFDB);
  static const success = Color(0xFF53745A);
  static const error = Color(0xFFBE4F62);
  static const background = Color(0xFFF5F5F5);
}

String formatRupiah(double number) {
  return 'Rp ${number.toInt().toString().replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.')}';
}

class CheckoutPage extends StatefulWidget {
  final List<Product> cart;
  const CheckoutPage({super.key, required this.cart});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late List<Product> _localCart;
  String _selectedPayment = 'QRIS';
  late TextEditingController _cashCtrl;
  final TextEditingController _buyerCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  UserModel? _session;
  CityOption? _selectedCity;
  List<CityOption> _cityOptions = [];
  List<ShippingOption> _shippingOptions = [];
  ShippingOption? _selectedShipping;
  String _selectedCourier = 'jne';
  bool _isSearchingCity = false;
  bool _isCheckingShipping = false;
  bool _isSubmitting = false;
  bool _cityIsMock = false;
  bool _shippingIsMock = false;
  XFile? _proofFile;
  Uint8List? _proofBytes;
  bool _isPaid = false;

  @override
  void initState() {
    super.initState();
    _localCart = List.from(widget.cart);
    _cashCtrl = TextEditingController(text: total.toInt().toString());
    _loadSession();
  }

  @override
  void dispose() {
    _cashCtrl.dispose();
    _buyerCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  double get subtotal => _localCart.fold(0, (sum, item) => sum + item.price);
  double get tax => subtotal * 0.1;
  double get shippingCost => _selectedShipping?.cost ?? 0;
  double get total => subtotal + tax + shippingCost;

  int get totalWeight {
    final weight = groupedCart.values.fold<int>(0, (sum, item) {
      final Product product = item['product'];
      final int qty = item['qty'];
      return sum + product.berat * qty;
    });
    return weight < 1 ? 1 : weight;
  }

  Map<int, Map<String, dynamic>> get groupedCart {
    Map<int, Map<String, dynamic>> map = {};
    for (var p in _localCart) {
      if (map.containsKey(p.id)) {
        map[p.id]!['qty'] += 1;
      } else {
        map[p.id] = {'product': p, 'qty': 1};
      }
    }
    return map;
  }

  double get change {
    double cash = double.tryParse(_cashCtrl.text.replaceAll('.', '')) ?? 0;
    return (cash >= total) ? (cash - total) : 0;
  }

  bool get isInsufficient {
    if (_selectedPayment != 'Tunai') return false;
    double cash = double.tryParse(_cashCtrl.text.replaceAll('.', '')) ?? 0;
    return cash < total;
  }

  double get cashAmount =>
      double.tryParse(_cashCtrl.text.replaceAll('.', '')) ?? 0;

  void _syncCashAmount() {
    _cashCtrl.text = total.toInt().toString();
  }

  void _clearShippingQuote() {
    _shippingOptions = [];
    _selectedShipping = null;
    _shippingIsMock = false;
  }

  Future<void> _loadSession() async {
    final session = await AuthService.getSession();
    if (!mounted) return;
    setState(() {
      _session = session;
      if (_buyerCtrl.text.trim().isEmpty) {
        _buyerCtrl.text = session?.name.isNotEmpty == true
            ? session!.name
            : session?.userId ?? '';
      }
    });
  }

  Future<void> _syncCartToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final cartIds = _localCart.map((p) => p.id.toString()).toList();
    await prefs.setStringList('cartIds', cartIds);
  }

  void _incrementQuantity(Product p) {
    setState(() {
      _localCart.add(p);
      _clearShippingQuote();
      _syncCashAmount();
    });
    _syncCartToPrefs();
  }

  void _decrementQuantity(int productId) {
    setState(() {
      int index = _localCart.indexWhere((p) => p.id == productId);
      if (index != -1) {
        _localCart.removeAt(index);
        _clearShippingQuote();
        _syncCashAmount();
      }
    });
    _syncCartToPrefs();
  }

  void _removeItemCompletely(int productId) {
    setState(() {
      _localCart.removeWhere((p) => p.id == productId);
      _clearShippingQuote();
      _syncCashAmount();
    });
    _syncCartToPrefs();
  }

  void _setCashAmount(double amount) {
    setState(() {
      _cashCtrl.text = amount.toInt().toString();
      _isPaid = false;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: CheckoutColors.mocha),
    );
  }

  Future<void> _searchCity() async {
    final query = _cityCtrl.text.trim();
    if (query.isEmpty) {
      _showMessage('Masukkan nama kota tujuan terlebih dahulu.');
      return;
    }

    setState(() {
      _isSearchingCity = true;
      _cityOptions = [];
      _cityIsMock = false;
    });
    try {
      final result = await TransaksiService.searchCity(query);
      if (!mounted) return;
      setState(() {
        _cityOptions = result.cities;
        _cityIsMock = result.isMock;
        _isSearchingCity = false;
      });
      if (result.cities.isEmpty) _showMessage('Kota tujuan tidak ditemukan.');
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isSearchingCity = false);
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _checkShipping() async {
    final city = _selectedCity;
    if (city == null) {
      _showMessage('Pilih kota tujuan terlebih dahulu.');
      return;
    }
    setState(() {
      _isCheckingShipping = true;
      _shippingOptions = [];
      _selectedShipping = null;
      _shippingIsMock = false;
    });
    try {
      final result = await TransaksiService.getShippingCosts(
        destinationId: city.id,
        weight: totalWeight,
        courier: _selectedCourier,
      );
      if (!mounted) return;
      setState(() {
        _shippingOptions = result.options;
        _shippingIsMock = result.isMock;
        _isCheckingShipping = false;
      });
      if (result.options.isEmpty) {
        _showMessage('Paket ongkir untuk kota tersebut tidak tersedia.');
      }
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _isCheckingShipping = false);
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _pickProof() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _proofFile = file;
        _proofBytes = bytes;
      });
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _submitCheckout() async {
    if (_isSubmitting) return;
    final session = _session;
    final city = _selectedCity;
    final shipping = _selectedShipping;
    if (session == null || city == null || shipping == null) return;

    setState(() => _isSubmitting = true);
    try {
      final paidAmount = switch (_selectedPayment) {
        'Tunai' => cashAmount,
        'Midtrans' => 0.0,
        _ => total,
      };
      final changeAmount = _selectedPayment == 'Tunai'
          ? (paidAmount - total).clamp(0, double.infinity).toDouble()
          : 0.0;
      final items = groupedCart.values.map((item) {
        final Product product = item['product'];
        final int qty = item['qty'];
        return TransaksiItem(
          kdBrg: product.kdBrg,
          nmBrg: product.name,
          harga: product.price,
          qty: qty,
          subtotal: product.price * qty,
        );
      }).toList();
      final transaction = await TransaksiService.checkout(
        userId: session.id,
        namaPembeli: _buyerCtrl.text.trim(),
        alamatTujuan: _addressCtrl.text.trim(),
        kotaTujuan: city.label,
        destinationId: city.id,
        kurir: _selectedCourier,
        paketOngkir: '${shipping.service} - ${shipping.description}',
        totalBerat: totalWeight,
        subtotal: subtotal,
        pajak: tax,
        ongkir: shipping.cost,
        totalBayar: total,
        metodeBayar: _selectedPayment,
        jumlahBayar: paidAmount,
        kembalian: changeAmount,
        items: items,
      );

      if (_selectedPayment == 'Midtrans') {
        Map<String, dynamic>? snap;
        String? snapError;
        try {
          snap = await TransaksiService.createMidtransSnap(
            idJual: transaction.idJual,
          );
        } on Exception catch (error) {
          snapError = error.toString().replaceFirst('Exception: ', '');
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('cartIds');
        if (!mounted) return;
        setState(() {
          _localCart.clear();
          _isPaid = true;
          _isSubmitting = false;
        });
        final itemSummary = transaction.items
            .map((item) => '${item.nmBrg} x${item.qty}')
            .join(', ');
        _showMidtransReceiptDialog(
          id: transaction.idJual,
          total: transaction.totalBayar > 0 ? transaction.totalBayar : total,
          paymentUrl: snap?['paymentUrl'] as String?,
          errorMessage: snapError,
          items: itemSummary,
        );
        return;
      }

      String proofMessage = 'Bukti pembayaran tidak dilampirkan.';
      if (_proofFile != null) {
        try {
          await TransaksiService.uploadBuktiBayar(
            idJual: transaction.idJual,
            file: _proofFile!,
          );
          proofMessage = 'Bukti pembayaran berhasil diunggah.';
        } on Exception catch (error) {
          proofMessage =
              'Transaksi tersimpan, tetapi upload bukti gagal: '
              '${error.toString().replaceFirst('Exception: ', '')}';
        }
      } else if (_selectedPayment != 'Tunai') {
        proofMessage = 'Bukti bayar belum diunggah. Anda dapat mengunggahnya dari Pesanan.';
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cartIds');
      if (!mounted) return;
      setState(() {
        _localCart.clear();
        _isPaid = true;
        _isSubmitting = false;
      });
      if (_proofFile != null &&
          !proofMessage.startsWith('Bukti pembayaran berhasil')) {
        _showMessage(proofMessage);
      }
      final itemSummary = transaction.items
          .map((item) => '${item.nmBrg} x${item.qty}')
          .join(', ');
      _showReceiptDialog(
        transaction.idJual,
        transaction.tanggal.isEmpty
            ? DateTime.now().toIso8601String()
            : transaction.tanggal,
        transaction.totalBayar > 0 ? transaction.totalBayar : total,
        transaction.metodeBayar.isEmpty
            ? _selectedPayment
            : transaction.metodeBayar,
        paidAmount,
        changeAmount,
        itemSummary,
        transaction: transaction,
        proofMessage: proofMessage,
      );
    } on Exception catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted && _isSubmitting) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _paymentOptionCard({
    required double width,
    required String method,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _selectedPayment == method;
    return SizedBox(
      width: width,
      child: HoverablePaymentCard(
        onTap: () => setState(() {
          _selectedPayment = method;
          _isPaid = false;
        }),
        isSelected: selected,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: CheckoutColors.mochaDark, size: 20),
                const Spacer(),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    color: CheckoutColors.pinkMid,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              method,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.bold,
                color: CheckoutColors.mochaDark,
              ),
            ),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                color: CheckoutColors.mochaMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShippingSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CheckoutColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengiriman & Ongkir',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: CheckoutColors.mochaDark,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _buyerCtrl,
            decoration: const InputDecoration(labelText: 'Nama Pembeli'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _addressCtrl,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Alamat Tujuan'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cityCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchCity(),
                  onChanged: (value) {
                    if (_selectedCity != null &&
                        value != _selectedCity!.label) {
                      setState(() {
                        _selectedCity = null;
                        _cityIsMock = false;
                        _clearShippingQuote();
                        _syncCashAmount();
                      });
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Kota Tujuan',
                    hintText: 'Cari nama kota',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Cari kota',
                onPressed: _isSearchingCity ? null : _searchCity,
                icon: _isSearchingCity
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
              ),
            ],
          ),
          if (_cityIsMock)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Mode Simulasi Lokal',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: CheckoutColors.mochaMuted,
                ),
              ),
            ),
          if (_cityOptions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: CheckoutColors.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: _cityOptions.take(6).map((city) {
                  return ListTile(
                    dense: true,
                    title: Text(
                      city.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      setState(() {
                        _selectedCity = city;
                        _cityCtrl.text = city.label;
                        _cityOptions = [];
                        _shippingOptions = [];
                        _selectedShipping = null;
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          if (_selectedCity != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Tujuan dipilih: ${_selectedCity!.label}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: CheckoutColors.success,
                ),
              ),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedCourier,
            decoration: const InputDecoration(labelText: 'Kurir'),
            items: const [
              DropdownMenuItem(value: 'jne', child: Text('JNE')),
              DropdownMenuItem(value: 'pos', child: Text('POS Indonesia')),
              DropdownMenuItem(value: 'tiki', child: Text('TIKI')),
            ],
            onChanged: (courier) {
              if (courier == null) return;
              setState(() {
                _selectedCourier = courier;
                _shippingOptions = [];
                _selectedShipping = null;
                _shippingIsMock = false;
                _syncCashAmount();
              });
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Berat total: $totalWeight gram',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: CheckoutColors.mochaMuted,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isCheckingShipping ? null : _checkShipping,
              icon: _isCheckingShipping
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.local_shipping_outlined),
              label: const Text('Cek Ongkir'),
            ),
          ),
          if (_shippingIsMock)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Mode Simulasi Lokal',
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: CheckoutColors.mochaMuted,
                ),
              ),
            ),
          ..._shippingOptions.map((option) {
            final isSelected = _selectedShipping == option;
            return InkWell(
              onTap: () => setState(() {
                _selectedShipping = option;
                _syncCashAmount();
              }),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? CheckoutColors.pinkLight
                      : CheckoutColors.cream,
                  border: Border.all(
                    color: isSelected
                        ? CheckoutColors.pink
                        : CheckoutColors.line,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: CheckoutColors.mocha,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${option.service} - ${option.description}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.bold,
                              color: CheckoutColors.mochaDark,
                            ),
                          ),
                          if (option.etd.isNotEmpty)
                            Text(
                              'Estimasi ${option.etd}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                fontSize: 11,
                                color: CheckoutColors.mochaMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(
                        formatRupiah(option.cost),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.bold,
                          color: CheckoutColors.mochaDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProofSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CheckoutColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bukti Pembayaran',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: CheckoutColors.mochaDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Opsional saat checkout; bukti dapat diunggah nanti dari Pesanan.',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: CheckoutColors.mochaMuted,
            ),
          ),
          if (_proofBytes != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                _proofBytes!,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
            if (_proofFile != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _proofFile!.name,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: CheckoutColors.mochaMuted,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickProof,
            icon: const Icon(Icons.upload_file),
            label: Text(
              _proofFile == null ? 'Pilih Foto Bukti' : 'Ganti Foto Bukti',
            ),
          ),
        ],
      ),
    );
  }

  void _processPayment() {
    if (_isSubmitting || _localCart.isEmpty) return;
    if (_session == null || _session!.id <= 0) {
      _showMessage('Sesi kasir tidak valid. Silakan login ulang.');
      return;
    }
    if (_buyerCtrl.text.trim().isEmpty ||
        _addressCtrl.text.trim().isEmpty ||
        _selectedCity == null ||
        _selectedShipping == null) {
      _showMessage(
        'Lengkapi nama, alamat, kota, dan pilih paket ongkir terlebih dahulu.',
      );
      return;
    }
    if (isInsufficient) {
      _showMessage('Jumlah uang tunai belum mencukupi total pembayaran.');
      return;
    }

    if (_selectedPayment == 'QRIS') {
      showMokaDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: CheckoutColors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Scan QRIS Pelanggan',
                  style: GoogleFonts.dmSans(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: CheckoutColors.mochaDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: ${formatRupiah(total)}',
                  style: GoogleFonts.vt323(
                    fontSize: 24,
                    color: CheckoutColors.pinkMid,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: CheckoutColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: CheckoutColors.line, width: 2),
                  ),
                  child: const Icon(
                    Icons.qr_code_2,
                    size: 200,
                    color: CheckoutColors.mochaDark,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Menunggu verifikasi pembayaran...',
                  style: GoogleFonts.dmSans(color: CheckoutColors.mochaMuted),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CheckoutColors.mocha,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _submitCheckout();
                    },
                    child: Text(
                      'Konfirmasi Pembayaran Lunas',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.bold,
                        color: CheckoutColors.pinkLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      _submitCheckout();
    }
  }

  // WIDGET STRUK KERTAS TERMAL
  void _showReceiptDialog(
    String id,
    String date,
    double finalTotal,
    String method,
    double cash,
    double changeAmt,
    String items, {
    TransaksiModel? transaction,
    String proofMessage = '',
  }) {
    showMokaDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFFFAFAFA),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: CheckoutColors.line, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'MOKA KASIR',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.vt323(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Text(
                  'Jl. Shibuya Crossing No. 8',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.vt323(fontSize: 16, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                Text(
                  '- - - - - - - - - - - - - - - - - - - - - - -',
                  maxLines: 1,
                  style: GoogleFonts.vt323(color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Text(
                  'ID Trx : $id',
                  style: GoogleFonts.vt323(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'Tanggal: $date',
                  style: GoogleFonts.vt323(fontSize: 16, color: Colors.black),
                ),
                Text(
                  'Kasir  : ${_session?.name ?? _session?.userId ?? 'Kasir'}',
                  style: GoogleFonts.vt323(fontSize: 16, color: Colors.black),
                ),
                const SizedBox(height: 8),
                Text(
                  '- - - - - - - - - - - - - - - - - - - - - - -',
                  maxLines: 1,
                  style: GoogleFonts.vt323(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                Text(
                  items.isEmpty ? 'Tidak ada rincian item.' : items,
                  style: GoogleFonts.vt323(fontSize: 18, color: Colors.black),
                ),
                if (transaction != null) ...[
                  const SizedBox(height: 8),
                  _receiptRow('Subtotal', formatRupiah(transaction.subtotal)),
                  _receiptRow('PB1 (10%)', formatRupiah(transaction.pajak)),
                  _receiptRow('Ongkir', formatRupiah(transaction.ongkir)),
                  Text(
                    'Kurir: ${transaction.kurir} ${transaction.paketOngkir}',
                    style: GoogleFonts.vt323(fontSize: 14, color: Colors.black),
                  ),
                  Text(
                    'Tujuan: ${transaction.kotaTujuan}',
                    style: GoogleFonts.vt323(fontSize: 14, color: Colors.black),
                  ),
                  Text(
                    'Status: ${transaction.status.isEmpty ? 'Tersimpan' : transaction.status}',
                    style: GoogleFonts.vt323(fontSize: 14, color: Colors.black),
                  ),
                  Text(
                    proofMessage,
                    style: GoogleFonts.vt323(fontSize: 13, color: Colors.black),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  '- - - - - - - - - - - - - - - - - - - - - - -',
                  maxLines: 1,
                  style: GoogleFonts.vt323(color: Colors.black54),
                ),
                const SizedBox(height: 8),
                _receiptRow('TOTAL BAYAR', formatRupiah(finalTotal)),
                _receiptRow('METODE BAYAR', method),
                if (method == 'Tunai') ...[
                  _receiptRow('UANG DITERIMA', formatRupiah(cash)),
                  _receiptRow('KEMBALIAN', formatRupiah(changeAmt)),
                ],
                const SizedBox(height: 16),
                Text(
                  '- - - - - - - - - - - - - - - - - - - - - - -',
                  maxLines: 1,
                  style: GoogleFonts.vt323(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                Text(
                  'TERIMA KASIH',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.vt323(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckoutColors.mocha,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: Text(
                    'Cetak & Selesai',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.bold,
                      color: CheckoutColors.pinkLight,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMidtransReceiptDialog({
    required String id,
    required double total,
    required String? paymentUrl,
    required String? errorMessage,
    required String items,
  }) {
    showMokaDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFFFAFAFA),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border.all(color: CheckoutColors.line, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'MOKA KASIR',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.vt323(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                _receiptRow('ID Transaksi', id),
                _receiptRow('TOTAL BAYAR', formatRupiah(total)),
                _receiptRow('STATUS', 'Menunggu Pembayaran'),
                if (items.isNotEmpty) ...[
                  const Divider(height: 24),
                  Text(
                    items,
                    style: GoogleFonts.vt323(fontSize: 18, color: Colors.black),
                  ),
                ],
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Transaksi sudah tersimpan di Pesanan. Pembayaran dapat '
                    'dicoba kembali dari sana.\n$errorMessage',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: CheckoutColors.error,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Text(
                    'Pembayaran aman diproses melalui halaman resmi Midtrans.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: CheckoutColors.mochaMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckoutColors.mocha,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: paymentUrl == null || paymentUrl.trim().isEmpty
                      ? null
                      : () async {
                          final uri = Uri.tryParse(paymentUrl);
                          if (uri == null ||
                              !const {
                                'http',
                                'https',
                              }.contains(uri.scheme.toLowerCase())) {
                            _showMessage(
                              'Link pembayaran Midtrans tidak valid.',
                            );
                            return;
                          }
                          try {
                            final opened = await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                            if (!opened) {
                              _showMessage(
                                'Halaman pembayaran Midtrans tidak dapat dibuka.',
                              );
                            }
                          } on Exception catch (error) {
                            _showMessage(
                              'Gagal membuka Midtrans: '
                              '${error.toString().replaceFirst('Exception: ', '')}',
                            );
                          }
                        },
                  child: Text(
                    'Bayar via Midtrans →',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.bold,
                      color: CheckoutColors.pinkLight,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context);
                  },
                  child: const Text('Selesai / Cek di Pesanan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.vt323(fontSize: 14, color: Colors.black54),
          ),
          Text(
            value,
            style: GoogleFonts.vt323(fontSize: 14, color: Colors.black),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CheckoutColors.background,
      appBar: AppBar(
        backgroundColor: CheckoutColors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: CheckoutColors.mochaDark,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Review & Terminal Kasir',
          style: GoogleFonts.dmSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: CheckoutColors.mochaDark,
          ),
        ),
      ),
      body: SafeArea(
        child: _localCart.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.remove_shopping_cart_outlined,
                      size: 80,
                      color: CheckoutColors.mochaMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada menu yang dicatat.',
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        color: CheckoutColors.mochaMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CheckoutColors.mocha,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Kembali ke Katalog',
                        style: GoogleFonts.dmSans(
                          color: CheckoutColors.pinkLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. KARTU INFORMASI SHIFT
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CheckoutColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: CheckoutColors.pinkLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.tablet_mac,
                              color: CheckoutColors.mocha,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pencatatan Pesanan Kasir',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    color: CheckoutColors.mochaMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Shift Kasir: Pagi (Moka Shibuya)',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: CheckoutColors.mochaDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. REVIEW & EDIT PESANAN (TABLET KASIR STYLE)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CheckoutColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Daftar Pesanan Pelanggan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: CheckoutColors.mochaDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${_localCart.length} Item',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  color: CheckoutColors.mochaMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ...groupedCart.values.toList().asMap().entries.map((
                            entry,
                          ) {
                            final item = entry.value;
                            final Product p = item['product'];
                            final int qty = item['qty'];
                            return MokaStaggerItem(
                              index: entry.key,
                              playKey: _localCart.length,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: CheckoutColors.cream,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: CheckoutColors.line,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ProductImage(
                                      imagePath: p.image,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            style: GoogleFonts.dmSans(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: CheckoutColors.mochaDark,
                                            ),
                                          ),
                                          Text(
                                            formatRupiah(p.price),
                                            style: GoogleFonts.dmSans(
                                              fontSize: 12,
                                              color: CheckoutColors.mochaMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                            color: CheckoutColors.mocha,
                                          ),
                                          onPressed: () =>
                                              _decrementQuantity(p.id),
                                          iconSize: 22,
                                          constraints: const BoxConstraints(),
                                          padding: EdgeInsets.zero,
                                          tooltip: 'Kurangi 1',
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Text(
                                            '$qty',
                                            style: GoogleFonts.vt323(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: CheckoutColors.mochaDark,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: CheckoutColors.mocha,
                                          ),
                                          onPressed: () =>
                                              _incrementQuantity(p),
                                          iconSize: 22,
                                          constraints: const BoxConstraints(),
                                          padding: EdgeInsets.zero,
                                          tooltip: 'Tambah 1',
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: CheckoutColors.error,
                                          ),
                                          onPressed: () =>
                                              _removeItemCompletely(p.id),
                                          iconSize: 22,
                                          constraints: const BoxConstraints(),
                                          padding: EdgeInsets.zero,
                                          tooltip: 'Hapus Menu',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildShippingSection(),
                    const SizedBox(height: 16),
                    if (_selectedPayment != 'Midtrans') ...[
                      _buildProofSection(),
                      const SizedBox(height: 16),
                    ],

                    // 3. METODE PEMBAYARAN
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CheckoutColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Metode Pembayaran',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: CheckoutColors.mochaDark,
                            ),
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = (constraints.maxWidth - 12) / 2;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _paymentOptionCard(
                                    width: width,
                                    method: 'QRIS',
                                    subtitle: 'QR code QRIS',
                                    icon: Icons.qr_code_2_rounded,
                                  ),
                                  _paymentOptionCard(
                                    width: width,
                                    method: 'Transfer',
                                    subtitle: 'Upload bukti bayar',
                                    icon: Icons.account_balance,
                                  ),
                                  _paymentOptionCard(
                                    width: width,
                                    method: 'Midtrans',
                                    subtitle: 'VA / QRIS / E-Wallet otomatis',
                                    icon: Icons.lock_outline,
                                  ),
                                  _paymentOptionCard(
                                    width: width,
                                    method: 'Tunai',
                                    subtitle: 'Pembayaran langsung',
                                    icon: Icons.money,
                                  ),
                                ],
                              );
                            },
                          ),
                          if (_selectedPayment == 'Midtrans') ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: CheckoutColors.pinkLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: CheckoutColors.line),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    color: CheckoutColors.mochaDark,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Pembayaran diproses otomatis melalui '
                                      'halaman resmi Midtrans setelah '
                                      'konfirmasi pesanan.',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 12,
                                        color: CheckoutColors.mochaDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_selectedPayment == 'Tunai') ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: CheckoutColors.white,
                                border: Border.all(color: CheckoutColors.line),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Nominal uang diterima:',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 10,
                                      color: CheckoutColors.mochaMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: CheckoutColors.white,
                                      border: Border.all(
                                        color: isInsufficient
                                            ? CheckoutColors.error
                                            : CheckoutColors.line,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          'Rp',
                                          style: GoogleFonts.vt323(
                                            fontSize: 22,
                                            color: CheckoutColors.mochaDark,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: _cashCtrl,
                                            keyboardType: TextInputType.number,
                                            style: GoogleFonts.dmSans(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: CheckoutColors.mochaDark,
                                            ),
                                            decoration: const InputDecoration(
                                              border: InputBorder.none,
                                              hintText: '0',
                                              isDense: true,
                                            ),
                                            onChanged: (_) => setState(() {}),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      _buildCashPresetBtn(total, 'Uang Pas'),
                                      const SizedBox(width: 8),
                                      _buildCashPresetBtn(100000, 'Rp 100rb'),
                                      const SizedBox(width: 8),
                                      _buildCashPresetBtn(200000, 'Rp 200rb'),
                                    ],
                                  ),
                                  if (change > 0 && !isInsufficient)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Kembalian Kasir:',
                                            style: GoogleFonts.dmSans(
                                              color: CheckoutColors.mochaMuted,
                                            ),
                                          ),
                                          Text(
                                            formatRupiah(change),
                                            style: GoogleFonts.dmSans(
                                              fontWeight: FontWeight.bold,
                                              color: CheckoutColors.success,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (isInsufficient)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text(
                                        'Uang tunai kurang ${formatRupiah(total - cashAmount)}',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 12,
                                          color: CheckoutColors.error,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. RINCIAN PEMBAYARAN
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CheckoutColors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rincian Transaksi',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: CheckoutColors.mochaDark,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Subtotal (${_localCart.length} item)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    color: CheckoutColors.mochaMuted,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupiah(subtotal),
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.bold,
                                  color: CheckoutColors.mochaDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'PB1 (10%)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    color: CheckoutColors.mochaMuted,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupiah(tax),
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.bold,
                                  color: CheckoutColors.mochaDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Ongkir',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    color: CheckoutColors.mochaMuted,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupiah(shippingCost),
                                style: GoogleFonts.dmSans(
                                  fontWeight: FontWeight.bold,
                                  color: CheckoutColors.mochaDark,
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Total Bayar',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: CheckoutColors.mochaDark,
                                  ),
                                ),
                              ),
                              Text(
                                formatRupiah(total),
                                style: GoogleFonts.vt323(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: CheckoutColors.pinkMid,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: _localCart.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CheckoutColors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Pembayaran',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: CheckoutColors.mochaMuted,
                            ),
                          ),
                          Text(
                            formatRupiah(total),
                            style: GoogleFonts.dmSans(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: CheckoutColors.mochaDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: (isInsufficient || _isPaid || _isSubmitting)
                          ? 0.5
                          : 1.0,
                      child: MokaPressable(
                        enabled: !(isInsufficient || _isPaid || _isSubmitting),
                        hapticForChild: true,
                        child: ElevatedButton(
                          onPressed:
                              (isInsufficient || _isPaid || _isSubmitting)
                              ? null
                              : _processPayment,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CheckoutColors.mocha,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: CheckoutColors.pinkLight,
                                  ),
                                )
                              : Text(
                                  _isPaid ? 'Sudah Dibayar' : 'Proses Bayar',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: CheckoutColors.pinkLight,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCashPresetBtn(double amount, String label) {
    bool isSelected = (_cashCtrl.text == amount.toInt().toString());
    return Expanded(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: MokaPressable(
          onTap: () => _setCashAmount(amount),
          child: AnimatedContainer(
            duration: MokaMotion.durationOf(context, MokaMotion.micro),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? CheckoutColors.pink : CheckoutColors.white,
              border: Border.all(
                color: isSelected ? CheckoutColors.pink : CheckoutColors.line,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? CheckoutColors.mochaDark
                      : CheckoutColors.mochaMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HoverablePaymentCard extends StatefulWidget {
  final Widget child;
  final bool isSelected;
  final VoidCallback onTap;

  const HoverablePaymentCard({
    super.key,
    required this.child,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<HoverablePaymentCard> createState() => _HoverablePaymentCardState();
}

class _HoverablePaymentCardState extends State<HoverablePaymentCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: MokaPressable(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered ? 1.02 : 1.0,
          duration: MokaMotion.durationOf(context, MokaMotion.micro),
          child: AnimatedContainer(
            duration: MokaMotion.durationOf(context, MokaMotion.short),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.isSelected
                  ? CheckoutColors.pinkLight
                  : CheckoutColors.white,
              border: Border.all(
                color: widget.isSelected
                    ? CheckoutColors.pink
                    : (_isHovered ? CheckoutColors.pink : CheckoutColors.line),
                width: widget.isSelected || _isHovered ? 2.0 : 1.0,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: _isHovered
                  ? [
                      BoxShadow(
                        color: CheckoutColors.pinkLight.withValues(alpha: 0.5),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
