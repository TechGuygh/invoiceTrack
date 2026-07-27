import '../models/customer.dart';
import '../models/product.dart';
import '../utils/constants.dart';

/// Initial catalog and optional sample data mirroring the
/// "SME Ghana Invoice & Quotation Tracker" spreadsheet.
class SeedData {
  SeedData._();

  static const Map<String, String> defaultSettings = {
    AppConst.kBusinessName: 'My Laptop Accessories Shop',
    AppConst.kOwnerName: '',
    AppConst.kLocation: 'Accra, Ghana',
    AppConst.kPhone: '',
    AppConst.kEmail: '',
    AppConst.kTin: '',
    AppConst.kVatRate: '15',
  };

  static const List<Product> products = [
    Product(code: 'LAP-001', name: 'Laptop Cooling Pad (USB)', category: 'Cooling', costPrice: 65, sellingPrice: 120, stockQty: 15, reorderLevel: 5, supplier: 'Accra Tech Distributors'),
    Product(code: 'LAP-002', name: 'Laptop Stand (Adjustable, Aluminium)', category: 'Ergonomics', costPrice: 90, sellingPrice: 175, stockQty: 10, reorderLevel: 3, supplier: 'Accra Tech Distributors', notes: '6 height levels'),
    Product(code: 'LAP-003', name: 'USB-C Hub 7-in-1 (100W PD)', category: 'Connectivity', costPrice: 180, sellingPrice: 350, stockQty: 8, reorderLevel: 3, supplier: 'Global Gadgets GH', notes: 'HDMI + USB + SD + PD'),
    Product(code: 'LAP-004', name: 'Wireless Mouse (Logitech M235)', category: 'Input Devices', costPrice: 120, sellingPrice: 220, stockQty: 20, reorderLevel: 6, supplier: 'Logitech Ghana', notes: '2.4GHz dongle'),
    Product(code: 'LAP-005', name: 'Wireless Keyboard (Bluetooth)', category: 'Input Devices', costPrice: 150, sellingPrice: 280, stockQty: 12, reorderLevel: 4, supplier: 'Logitech Ghana', notes: 'Multi-device'),
    Product(code: 'LAP-006', name: 'HDMI Cable 2m (4K)', category: 'Cables', costPrice: 30, sellingPrice: 60, stockQty: 30, reorderLevel: 10, supplier: 'Cable Pro GH'),
    Product(code: 'LAP-007', name: 'USB-A to USB-C Cable 1m', category: 'Cables', costPrice: 20, sellingPrice: 45, stockQty: 40, reorderLevel: 15, supplier: 'Cable Pro GH', notes: 'Fast charge'),
    Product(code: 'LAP-008', name: 'Laptop Bag 15.6" (Waterproof)', category: 'Carry & Storage', costPrice: 85, sellingPrice: 180, stockQty: 18, reorderLevel: 5, supplier: 'BagTech GH', notes: 'Shoulder strap'),
    Product(code: 'LAP-009', name: 'Laptop Sleeve 13" (Neoprene)', category: 'Carry & Storage', costPrice: 45, sellingPrice: 95, stockQty: 20, reorderLevel: 5, supplier: 'BagTech GH', notes: 'Slim design'),
    Product(code: 'LAP-010', name: 'Screen Protector 14" (Anti-glare)', category: 'Accessories', costPrice: 20, sellingPrice: 55, stockQty: 25, reorderLevel: 8, supplier: 'ScreenShield GH', notes: 'Tempered glass'),
    Product(code: 'LAP-011', name: 'Laptop Lock (Kensington)', category: 'Security', costPrice: 110, sellingPrice: 200, stockQty: 6, reorderLevel: 2, supplier: 'Global Gadgets GH', notes: 'Universal slot'),
    Product(code: 'LAP-012', name: 'External SSD 1TB (USB 3.2)', category: 'Storage', costPrice: 520, sellingPrice: 900, stockQty: 5, reorderLevel: 2, supplier: 'SanDisk GH', notes: '540MB/s read'),
    Product(code: 'LAP-013', name: 'USB Flash Drive 64GB', category: 'Storage', costPrice: 30, sellingPrice: 65, stockQty: 35, reorderLevel: 10, supplier: 'SanDisk GH', notes: 'USB 3.0'),
    Product(code: 'LAP-014', name: 'Laptop Docking Station (Triple Display)', category: 'Connectivity', costPrice: 380, sellingPrice: 680, stockQty: 4, reorderLevel: 2, supplier: 'Global Gadgets GH'),
    Product(code: 'LAP-015', name: 'Webcam 1080p (with Mic)', category: 'Peripherals', costPrice: 140, sellingPrice: 260, stockQty: 7, reorderLevel: 2, supplier: 'Accra Tech Distributors', notes: 'Plug & play'),
    Product(code: 'LAP-016', name: 'Laptop Privacy Screen 15.6"', category: 'Accessories', costPrice: 95, sellingPrice: 180, stockQty: 10, reorderLevel: 3, supplier: 'ScreenShield GH', notes: 'Anti-spy filter'),
    Product(code: 'LAP-017', name: 'Mini DisplayPort to HDMI Adapter', category: 'Cables', costPrice: 40, sellingPrice: 80, stockQty: 20, reorderLevel: 5, supplier: 'Cable Pro GH'),
    Product(code: 'LAP-018', name: 'Wireless Presenter (Laser Pointer)', category: 'Peripherals', costPrice: 120, sellingPrice: 220, stockQty: 8, reorderLevel: 3, supplier: 'Global Gadgets GH', notes: '100m range'),
  ];

  static const List<Customer> sampleCustomers = [
    Customer(name: 'Kofi Mensah', phone: '0244123456', email: 'kofi.mensah@gmail.com', location: 'Osu, Accra', type: 'Regular'),
    Customer(name: 'Ama Owusu', phone: '0277654321', email: 'ama.owusu@gmail.com', location: 'Dansoman, Accra', type: 'Regular'),
    Customer(name: 'Kwame Asante', phone: '0201987654', location: 'Kumasi', type: 'Wholesale', notes: 'Bulk buyer'),
    Customer(name: 'Abena Frimpong', phone: '0554321987', email: 'abena.f@yahoo.com', location: 'East Legon, Accra', type: 'New'),
    Customer(name: 'Yaw Darko', phone: '0242556789', location: 'Tema Community 9', type: 'New'),
    Customer(name: 'Efua Boateng', phone: '0266112233', email: 'efua.boateng@gmail.com', location: 'Takoradi', type: 'New'),
  ];
}
