// Sayfalama yardimcisi.
//
// ?page=&limit= parametreleri gonderilirse `{ items, total, page, limit, hasMore }`
// zarfinda, gonderilmezse eski davranisla duz dizi donulur (geriye uyumlu).
// Bocek: limit varsayilan 50, ust sinir 500.

function parsePagination(query = {}) {
  const hasPage = query.page !== undefined && query.page !== '';
  const hasLimit = query.limit !== undefined && query.limit !== '';

  if (!hasPage && !hasLimit) {
    return { paging: false };
  }

  const limit = Math.min(Math.max(Number(query.limit) || 50, 1), 500);
  const page = Math.max(Number(query.page) || 1, 1);
  const offset = (page - 1) * limit;

  return { paging: true, limit, page, offset };
}

function paginated(items, total, page, limit) {
  return {
    items,
    total,
    page,
    limit,
    hasMore: page * limit < total,
  };
}

module.exports = { parsePagination, paginated };
