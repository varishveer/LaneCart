const { getMarketplaceOverview } = require('../services/marketplace.service');
const CartOrder = require('../models/CartOrder');
const Enquiry = require('../models/Enquiry');
const ReturnRequest = require('../models/ReturnRequest');
const UpiPaymentRequest = require('../models/UpiPaymentRequest');

const MONTHLY_HISTORY_COUNT = 12;
const MONTHLY_TZ = 'Asia/Kolkata';

function startOfLocalDay(date = new Date()) {
  const d = new Date(date);
  d.setHours(0, 0, 0, 0);
  return d;
}

function buildRecentMonths(count = MONTHLY_HISTORY_COUNT) {
  const months = [];
  const now = new Date();
  for (let offset = count - 1; offset >= 0; offset -= 1) {
    const start = new Date(now.getFullYear(), now.getMonth() - offset, 1);
    const end = new Date(now.getFullYear(), now.getMonth() - offset + 1, 1);
    const key = `${start.getFullYear()}-${String(start.getMonth() + 1).padStart(2, '0')}`;
    months.push({
      key,
      label: start.toLocaleString('en-IN', {
        month: 'short',
        year: 'numeric',
        timeZone: MONTHLY_TZ,
      }),
      start,
      end,
      isCurrent: offset === 0,
    });
  }
  return months;
}

function mapMonthlyRows(rows = []) {
  return Object.fromEntries(rows.map((row) => [row._id, row]));
}

function monthKeyExpr(field) {
  return {
    $dateToString: {
      format: '%Y-%m',
      date: field,
      timezone: MONTHLY_TZ,
    },
  };
}

async function getMonthlyTransactionHistory(orderFilter = {}) {
  const months = buildRecentMonths();
  const rangeStart = months[0].start;

  const [ordersIn, delivered, cancelled, upiPaid, refunded] = await Promise.all([
    CartOrder.aggregate([
      { $match: { ...orderFilter, createdAt: { $gte: rangeStart } } },
      {
        $group: {
          _id: monthKeyExpr('$createdAt'),
          ordersIn: { $sum: 1 },
          orderValue: { $sum: '$totalAmount' },
          paidToVendors: { $sum: '$subtotal' },
          orderItems: { $sum: '$itemCount' },
          codOrders: {
            $sum: { $cond: [{ $eq: ['$paymentMethod', 'cod'] }, 1, 0] },
          },
          codValue: {
            $sum: {
              $cond: [
                { $eq: ['$paymentMethod', 'cod'] },
                '$totalAmount',
                0,
              ],
            },
          },
          codItems: {
            $sum: {
              $cond: [
                { $eq: ['$paymentMethod', 'cod'] },
                '$itemCount',
                0,
              ],
            },
          },
          upiOrders: {
            $sum: { $cond: [{ $eq: ['$paymentMethod', 'upi'] }, 1, 0] },
          },
          upiValue: {
            $sum: {
              $cond: [
                { $eq: ['$paymentMethod', 'upi'] },
                '$totalAmount',
                0,
              ],
            },
          },
          upiItems: {
            $sum: {
              $cond: [
                { $eq: ['$paymentMethod', 'upi'] },
                '$itemCount',
                0,
              ],
            },
          },
        },
      },
    ]),
    CartOrder.aggregate([
      {
        $match: {
          ...orderFilter,
          status: 'delivered',
          $or: [
            { 'statusTimestamps.deliveredAt': { $gte: rangeStart } },
            {
              'statusTimestamps.deliveredAt': null,
              updatedAt: { $gte: rangeStart },
            },
          ],
        },
      },
      {
        $addFields: {
          eventAt: {
            $ifNull: ['$statusTimestamps.deliveredAt', '$updatedAt'],
          },
        },
      },
      { $match: { eventAt: { $gte: rangeStart } } },
      {
        $group: {
          _id: monthKeyExpr('$eventAt'),
          delivered: { $sum: 1 },
          deliveredValue: { $sum: '$totalAmount' },
        },
      },
    ]),
    CartOrder.aggregate([
      {
        $match: {
          ...orderFilter,
          status: 'cancelled',
          $or: [
            { 'statusTimestamps.cancelledAt': { $gte: rangeStart } },
            {
              'statusTimestamps.cancelledAt': null,
              updatedAt: { $gte: rangeStart },
            },
          ],
        },
      },
      {
        $addFields: {
          eventAt: {
            $ifNull: ['$statusTimestamps.cancelledAt', '$updatedAt'],
          },
        },
      },
      { $match: { eventAt: { $gte: rangeStart } } },
      {
        $group: {
          _id: monthKeyExpr('$eventAt'),
          cancelled: { $sum: 1 },
        },
      },
    ]),
    UpiPaymentRequest.aggregate([
      {
        $match: {
          status: 'paid',
          updatedAt: { $gte: rangeStart },
        },
      },
      {
        $group: {
          _id: monthKeyExpr('$updatedAt'),
          upiPaid: { $sum: 1 },
          upiPaidValue: { $sum: '$amountInr' },
        },
      },
    ]),
    ReturnRequest.aggregate([
      {
        $match: {
          status: 'refunded',
          $or: [
            { 'statusTimestamps.closedAt': { $gte: rangeStart } },
            {
              'statusTimestamps.closedAt': null,
              updatedAt: { $gte: rangeStart },
            },
          ],
        },
      },
      {
        $addFields: {
          eventAt: {
            $ifNull: ['$statusTimestamps.closedAt', '$updatedAt'],
          },
        },
      },
      { $match: { eventAt: { $gte: rangeStart } } },
      {
        $group: {
          _id: monthKeyExpr('$eventAt'),
          refunds: { $sum: 1 },
          refundValue: { $sum: '$refundAmountInr' },
        },
      },
    ]),
  ]);

  const ordersInMap = mapMonthlyRows(ordersIn);
  const deliveredMap = mapMonthlyRows(delivered);
  const cancelledMap = mapMonthlyRows(cancelled);
  const upiPaidMap = mapMonthlyRows(upiPaid);
  const refundedMap = mapMonthlyRows(refunded);

  return months.map((month) => {
    const inRow = ordersInMap[month.key] || {};
    const outRow = deliveredMap[month.key] || {};
    const cancelRow = cancelledMap[month.key] || {};
    const upiRow = upiPaidMap[month.key] || {};
    const refundRow = refundedMap[month.key] || {};

    return {
      key: month.key,
      label: month.label,
      isCurrent: month.isCurrent,
      ordersIn: inRow.ordersIn || 0,
      orderValue: Math.round(inRow.orderValue || 0),
      orderItems: inRow.orderItems || 0,
      paidToVendors: Math.round(inRow.paidToVendors || 0),
      delivered: outRow.delivered || 0,
      deliveredValue: Math.round(outRow.deliveredValue || 0),
      cancelled: cancelRow.cancelled || 0,
      codOrders: inRow.codOrders || 0,
      codValue: Math.round(inRow.codValue || 0),
      codItems: inRow.codItems || 0,
      upiOrders: inRow.upiOrders || 0,
      upiValue: Math.round(inRow.upiValue || 0),
      upiItems: inRow.upiItems || 0,
      upiPaid: upiRow.upiPaid || 0,
      upiPaidValue: Math.round(upiRow.upiPaidValue || 0),
      refunds: refundRow.refunds || 0,
      refundValue: Math.round(refundRow.refundValue || 0),
    };
  });
}

function deliveredTodayFilter(dayStart, orderFilter = {}) {
  return {
    ...orderFilter,
    status: 'delivered',
    $or: [
      { 'statusTimestamps.deliveredAt': { $gte: dayStart } },
      {
        'statusTimestamps.deliveredAt': null,
        updatedAt: { $gte: dayStart },
      },
    ],
  };
}

function cancelledTodayFilter(dayStart, orderFilter = {}) {
  return {
    ...orderFilter,
    status: 'cancelled',
    $or: [
      { 'statusTimestamps.cancelledAt': { $gte: dayStart } },
      {
        'statusTimestamps.cancelledAt': null,
        updatedAt: { $gte: dayStart },
        createdAt: { $gte: dayStart },
      },
    ],
  };
}

async function getAdminMarketplaceOverview(req, res, next) {
  try {
    const market = req.query.market?.toString();
    const overview = await getMarketplaceOverview({ market });

    const orderFilter = market ? { market } : {};
    const enquiryFilter = market ? { market } : {};
    const dayStart = startOfLocalDay();

    const [
      orders,
      enquiries,
      todayIn,
      todayOut,
      todayCancelled,
      todayInAgg,
      todayOutAgg,
      upiPendingVerify,
      upiPaidToday,
      transactionMonthlyHistory,
    ] = await Promise.all([
      CartOrder.find(orderFilter).sort({ createdAt: -1 }).limit(200),
      Enquiry.find(enquiryFilter).sort({ createdAt: -1 }).limit(200),
      CartOrder.countDocuments({
        ...orderFilter,
        createdAt: { $gte: dayStart },
      }),
      CartOrder.countDocuments(deliveredTodayFilter(dayStart, orderFilter)),
      CartOrder.countDocuments(cancelledTodayFilter(dayStart, orderFilter)),
      CartOrder.aggregate([
        {
          $match: {
            ...orderFilter,
            createdAt: { $gte: dayStart },
          },
        },
        {
          $group: {
            _id: null,
            value: { $sum: '$totalAmount' },
            vendorValue: { $sum: '$subtotal' },
            items: { $sum: '$itemCount' },
            cod: {
              $sum: {
                $cond: [{ $eq: ['$paymentMethod', 'cod'] }, 1, 0],
              },
            },
            codValue: {
              $sum: {
                $cond: [
                  { $eq: ['$paymentMethod', 'cod'] },
                  '$totalAmount',
                  0,
                ],
              },
            },
            codItems: {
              $sum: {
                $cond: [
                  { $eq: ['$paymentMethod', 'cod'] },
                  '$itemCount',
                  0,
                ],
              },
            },
            upi: {
              $sum: {
                $cond: [{ $eq: ['$paymentMethod', 'upi'] }, 1, 0],
              },
            },
            upiValue: {
              $sum: {
                $cond: [
                  { $eq: ['$paymentMethod', 'upi'] },
                  '$totalAmount',
                  0,
                ],
              },
            },
            upiItems: {
              $sum: {
                $cond: [
                  { $eq: ['$paymentMethod', 'upi'] },
                  '$itemCount',
                  0,
                ],
              },
            },
          },
        },
      ]),
      CartOrder.aggregate([
        { $match: deliveredTodayFilter(dayStart, orderFilter) },
        {
          $group: {
            _id: null,
            value: { $sum: '$totalAmount' },
          },
        },
      ]),
      UpiPaymentRequest.countDocuments({ status: 'customer_confirmed' }),
      UpiPaymentRequest.countDocuments({
        status: 'paid',
        updatedAt: { $gte: dayStart },
      }),
      getMonthlyTransactionHistory(orderFilter),
    ]);

    const activeStatuses = ['placed', 'confirming', 'out_for_delivery'];
    const active = orders.filter((row) =>
      activeStatuses.includes(row.status)
    ).length;

    const inAgg = todayInAgg[0] || {
      value: 0,
      vendorValue: 0,
      items: 0,
      cod: 0,
      codValue: 0,
      codItems: 0,
      upi: 0,
      upiValue: 0,
      upiItems: 0,
    };
    const outAgg = todayOutAgg[0] || { value: 0 };

    overview.orderStats = {
      total: orders.length,
      active,
      todayIn,
      todayOut,
      todayCancelled,
    };
    overview.transactionStats = {
      todayIn,
      todayOut,
      todayCancelled,
      active,
      todayOrderValue: Math.round(inAgg.value || 0),
      todayOrderItems: inAgg.items || 0,
      todayDeliveredValue: Math.round(outAgg.value || 0),
      todayCodOrders: inAgg.cod || 0,
      todayCodValue: Math.round(inAgg.codValue || 0),
      todayCodItems: inAgg.codItems || 0,
      todayUpiOrders: inAgg.upi || 0,
      todayUpiValue: Math.round(inAgg.upiValue || 0),
      todayUpiItems: inAgg.upiItems || 0,
      todayPaidToVendors: Math.round(inAgg.vendorValue || 0),
      upiPendingVerify,
      upiPaidToday,
      monthlyHistory: transactionMonthlyHistory,
    };
    overview.enquiryStats = {
      total: enquiries.length,
      searching: enquiries.filter((row) => row.status === 'searching').length,
      found: enquiries.filter((row) => row.status === 'found').length,
      notFound: enquiries.filter((row) => row.status === 'not_found').length,
    };

    res.json({
      success: true,
      data: overview,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminMarketplaceOverview,
};
