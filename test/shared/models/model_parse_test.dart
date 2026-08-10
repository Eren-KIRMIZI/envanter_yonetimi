import 'package:flutter_test/flutter_test.dart';
import 'package:stokya/shared/models/appointment_model.dart';
import 'package:stokya/shared/models/credit_model.dart';
import 'package:stokya/shared/models/note_model.dart';
import 'package:stokya/shared/models/product_model.dart';
import 'package:stokya/shared/models/sales_model.dart';
import 'package:stokya/shared/models/user_model.dart';

void main() {
  group('UserModel', () {
    test('fromJson alanlari dogru okur', () {
      final user = UserModel.fromJson(const {
        'id': 'u1',
        'email': 'a@b.com',
        'name': 'Ali',
        'role': 'admin',
        'businessName': 'Ali Nalbur',
        'phone': '0555',
        'createdAt': '2026-01-01T10:00:00.000Z',
        'lastLoginAt': '2026-02-01T10:00:00.000Z',
        'isActive': true,
        'productCount': 3,
        'categories': ['Nalburiye', 'Hirdevat'],
      });
      expect(user.id, 'u1');
      expect(user.email, 'a@b.com');
      expect(user.isAdmin, isTrue);
      expect(user.productCount, 3);
      expect(user.categories, ['Nalburiye', 'Hirdevat']);
    });

    test('eksik alanlarla default degerler kullanilir', () {
      final user = UserModel.fromJson(const {'id': 'u2'});
      expect(user.role, 'employee');
      expect(user.isActive, isTrue);
      expect(user.categories, isEmpty);
      expect(user.productCount, 0);
    });
  });

  group('ProductModel', () {
    test('fromJson alanlari dogru okur', () {
      final product = ProductModel.fromJson(const {
        'id': 'p1',
        'name': 'Civata',
        'brand': 'X',
        'barcode': '123',
        'sku': 'SKU1',
        'description': '3cm',
        'price': 2.5,
        'purchasePrice': 1.0,
        'unit': 'adet',
        'stock': 100,
        'minStock': 10,
        'imageUrls': ['https://cdn.example.com/a.png'],
        'category': 'Nalburiye',
        'createdAt': '2026-01-01T10:00:00.000Z',
        'updatedAt': '2026-01-02T10:00:00.000Z',
        'createdBy': 'u1',
        'isActive': true,
      });
      expect(product.price, 2.5);
      expect(product.stock, 100);
      expect(product.imageUrls, ['https://cdn.example.com/a.png']);
      expect(product.category, 'Nalburiye');
    });

    test('url zaten mutlak ise oldugu gibi kalir', () {
      final product = ProductModel.fromJson(const {
        'imageUrls': ['https://cdn.example.com/a.png'],
      });
      expect(product.imageUrls, ['https://cdn.example.com/a.png']);
    });
  });

  group('SalesModel', () {
    test('fromJson alanlari dogru okur', () {
      final sale = SalesModel.fromJson(const {
        'id': 's1',
        'productId': 'p1',
        'productName': 'Civata',
        'quantity': 10,
        'unitPrice': 2.5,
        'totalPrice': 25,
        'saleDate': '2026-01-05T10:00:00.000Z',
        'createdBy': 'u1',
        'creditId': 'c1',
        'saleType': 'credit',
        'purchasePrice': 1.0,
        'status': 'completed',
      });
      expect(sale.totalPrice, 25);
      expect(sale.saleType, 'credit');
      expect(sale.creditId, 'c1');
      expect(sale.quantity, 10);
    });

    test('bos json guvenli default degerler uretir', () {
      final sale = SalesModel.fromJson(const {});
      expect(sale.saleType, 'cash');
      expect(sale.status, 'completed');
      expect(sale.creditId, isNull);
    });
  });

  group('CreditModel', () {
    test('fromJson alanlari dogru okur', () {
      final credit = CreditModel.fromJson(const {
        'id': 'c1',
        'customerName': 'Ali',
        'customerSurname': 'Yilmaz',
        'customerPhone': '0555',
        'items': [
          {'productName': 'Civata', 'quantity': 5, 'unitPrice': 2.0}
        ],
        'totalAmount': 100,
        'paidAmount': 40,
        'createdAt': '2026-01-01T10:00:00.000Z',
        'dueDate': '2026-03-01T10:00:00.000Z',
        'status': 'active',
        'notes': 'not',
        'createdBy': 'u1',
        'payments': [
          {'amount': 40, 'date': '2026-01-02T10:00:00.000Z'}
        ],
      });
      expect(credit.customerName, 'Ali');
      expect(credit.totalAmount, 100);
      expect(credit.paidAmount, 40);
      expect(credit.status, 'active');
      expect(credit.items, hasLength(1));
      expect(credit.payments, hasLength(1));
    });
  });

  group('NoteModel', () {
    test('fromJson alanlari dogru okur', () {
      final note = NoteModel.fromJson(const {
        'id': 'n1',
        'title': 'Toplanti',
        'content': '10:00',
        'createdAt': '2026-01-01T10:00:00.000Z',
        'colorValue': 0xFF2196F3,
        'createdBy': 'u1',
        'hasReminder': true,
        'reminderDateTime': '2026-01-02T09:00:00.000Z',
        'repeatType': 'weekly',
        'customDays': [1, 15],
      });
      expect(note.title, 'Toplanti');
      expect(note.hasReminder, isTrue);
      expect(note.repeatType, 'weekly');
      expect(note.customDays, [1, 15]);
    });

    test('default degerler dogru', () {
      final note = NoteModel.fromJson(const {'id': 'n2'});
      expect(note.repeatType, RepeatType.none);
      expect(note.hasReminder, isFalse);
    });
  });

  group('AppointmentModel', () {
    test('fromJson alanlari dogru okur', () {
      final appt = AppointmentModel.fromJson(const {
        'id': 'a1',
        'businessId': 'u1',
        'customerName': 'Ali',
        'customerPhone': '0555',
        'customerEmail': 'ali@b.com',
        'appointmentDate': '2026-01-10T14:00:00.000Z',
        'status': 'confirmed',
        'notes': 'test',
        'createdAt': '2026-01-01T10:00:00.000Z',
      });
      expect(appt.customerName, 'Ali');
      expect(appt.status, 'confirmed');
      expect(appt.isConfirmed, isTrue);
      expect(appt.customerEmail, 'ali@b.com');
    });

    test('status helper' 'lari dogru calisir', () {
      expect(AppointmentModel.fromJson(const {'status': 'pending'}).isPending,
          isTrue);
      expect(AppointmentModel.fromJson(const {'status': 'cancelled'}).isCancelled,
          isTrue);
    });
  });
}
