const pg = require('pg');

// pg, BIGINT degerlerini string olarak doner; color_value icin rakama cevir
const BIGINT_TYPES = ['20'];
const parseBigInt = (val) => {
  if (val === null || val === undefined) return null;
  const n = Number(val);
  return Number.isFinite(n) ? n : val;
};

function setupPgTypes() {
  const types = pg.types;
  types.setTypeParser(20, parseBigInt);
}

setupPgTypes();

function iso(dt) {
  if (!dt) return null;
  return dt instanceof Date ? dt.toISOString() : dt;
}

function mapUser(row) {
  return {
    id: String(row.id),
    email: row.email,
    name: row.name,
    role: row.role,
    businessName: row.business_name,
    phone: row.phone,
    createdAt: iso(row.created_at),
    lastLoginAt: iso(row.last_login_at),
    isActive: row.is_active,
  };
}

function mapProduct(row) {
  return {
    id: String(row.id),
    name: row.name,
    brand: row.brand,
    barcode: row.barcode,
    sku: row.sku,
    description: row.description,
    price: row.price,
    purchasePrice: row.purchase_price,
    unit: row.unit,
    stock: row.stock,
    minStock: row.min_stock,
    imageUrls: row.image_urls || [],
    category: row.category,
    createdAt: iso(row.created_at),
    updatedAt: iso(row.updated_at),
    createdBy: row.created_by != null ? String(row.created_by) : '',
    isActive: row.is_active,
    metadata: row.metadata || null,
  };
}

function mapSale(row) {
  return {
    id: String(row.id),
    productId: row.product_id != null ? String(row.product_id) : '',
    productName: row.product_name,
    quantity: row.quantity,
    unitPrice: row.unit_price,
    totalPrice: row.total_price,
    saleDate: iso(row.sale_date),
    createdBy: row.created_by != null ? String(row.created_by) : '',
    creditId: row.credit_id != null ? String(row.credit_id) : null,
    saleType: row.sale_type,
    purchasePrice: row.purchase_price || 0,
    status: row.status || 'completed',
    refundedAt: iso(row.refunded_at),
    refundReason: row.refund_reason || null,
  };
}

function mapCredit(row) {
  return {
    id: String(row.id),
    customerName: row.customer_name,
    customerSurname: row.customer_surname,
    customerPhone: row.customer_phone,
    items: row.items || [],
    totalAmount: row.total_amount,
    paidAmount: row.paid_amount,
    remainingAmount: row.remaining_amount,
    createdAt: iso(row.created_at),
    dueDate: iso(row.due_date),
    status: row.status,
    notes: row.notes,
    createdBy: row.created_by != null ? String(row.created_by) : '',
    payments: row.payments || [],
  };
}

function mapNote(row) {
  return {
    id: String(row.id),
    title: row.title,
    content: row.content,
    createdAt: iso(row.created_at),
    updatedAt: iso(row.updated_at),
    colorValue: row.color_value != null ? Number(row.color_value) : 4280391667,
    createdBy: row.created_by != null ? String(row.created_by) : '',
    isActive: row.is_active,
    reminderDateTime: iso(row.reminder_datetime),
    hasReminder: row.has_reminder,
    repeatType: row.repeat_type,
    customDays: row.custom_days || null,
    notificationId: row.notification_id != null ? Number(row.notification_id) : null,
  };
}

function mapAppointment(row) {
  return {
    id: String(row.id),
    businessId: row.business_id != null ? String(row.business_id) : '',
    customerName: row.customer_name,
    customerPhone: row.customer_phone,
    customerEmail: row.customer_email,
    appointmentDate: iso(row.appointment_date),
    status: row.status,
    notes: row.notes,
    createdAt: iso(row.created_at),
  };
}

module.exports = {
  iso,
  mapUser,
  mapProduct,
  mapSale,
  mapCredit,
  mapNote,
  mapAppointment,
};
