'use client';

import Link from 'next/link';
import { useParams } from 'next/navigation';
import { useEffect, useMemo, useState } from 'react';
import VendorProfilePanel from '@/components/VendorProfilePanel';
import FilterChips from '@/components/ui/FilterChips';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { planLabel, statusBadgeClass } from '@/lib/vendorConstants';
import {
  APPAREL_TYPES,
  DECOR_ITEM_TYPES,
  DECOR_MATERIALS,
  JEWELRY_OCCASIONS,
  JEWELRY_TYPES,
  TOY_AGE_GROUPS,
  TOY_GIFT_TYPES,
  TOY_OCCASIONS,
  buildProductDetailsLine,
  emptyProductDetailFields,
  parseProductDetails,
  productDescriptionHint,
  productDetailsSectionTitle,
  productFormProfileForShop,
  productNameHint,
} from '@/lib/productFormConfig';
import {
  apiMultipart,
  apiRequest,
  customersApiRequest,
  resolveMediaUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const SIZE_PRESETS = ['S', 'M', 'L', 'XL', 'XXL', '3XL', 'Free Size', '28', '30', '32', '34', '36', '6', '7', '8', '9', '10'];

function emptyProductForm(categoryId = '') {
  return {
    name: '',
    minPrice: '',
    price: '',
    maxPrice: '',
    originalPrice: '',
    description: '',
    categoryId,
    stockLeft: '',
    hasSizeRequirement: false,
    availableSizes: [],
    sizeQuantities: {},
    customSizeInput: '',
    inStock: true,
    ...emptyProductDetailFields(),
  };
}

const TABS = [
  { id: 'overview', label: 'Overview' },
  { id: 'catalog', label: 'Catalog' },
  { id: 'orders', label: 'Orders' },
  { id: 'earnings', label: 'Earnings' },
  { id: 'profile', label: 'Profile' },
];

const EARNINGS_PERIOD_OPTIONS = [
  { value: 'today', label: 'Today' },
  { value: 'week', label: 'This week' },
  { value: 'month', label: 'This month' },
  { value: 'all', label: 'All time' },
];

const OVERVIEW_ORDER_FILTERS = [
  { value: 'total', label: 'Total' },
  { value: 'cancelled', label: 'Cancelled' },
  { value: 'returned', label: 'Returned' },
  { value: 'refund', label: 'Refund' },
  { value: 'exchange', label: 'Exchange' },
  { value: 'enquiry', label: 'Enquiry' },
];

function formatOverviewDate(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function formatOverviewMoney(value) {
  return `₹${Number(value || 0).toLocaleString('en-IN')}`;
}

function statusText(value) {
  return String(value || '—').replaceAll('_', ' ');
}

function vendorKeysMatch(candidate, vendorId, shopId) {
  const value = String(candidate || '').trim();
  if (!value) return false;
  const id = String(vendorId || '').trim();
  const shop = String(shopId || '').trim().toUpperCase();
  if (id && value === id) return true;
  if (shop && value.toUpperCase() === shop) return true;
  return false;
}

function cartOrderBelongsToVendor(order, vendorId, shopId) {
  return (order.items || []).some(
    (item) =>
      vendorKeysMatch(item.vendorId, vendorId, shopId) ||
      vendorKeysMatch(item.shopId, vendorId, shopId)
  );
}

function returnBelongsToVendor(row, vendorId, shopId) {
  if (vendorKeysMatch(row.assignedVendorId, vendorId, shopId)) return true;
  if ((row.vendors || []).some((vendor) => vendorKeysMatch(vendor.vendorId, vendorId, shopId) || vendorKeysMatch(vendor.shopId, vendorId, shopId))) {
    return true;
  }
  return (row.items || []).some(
    (item) =>
      vendorKeysMatch(item.vendorId, vendorId, shopId) ||
      vendorKeysMatch(item.shopId, vendorId, shopId)
  );
}

function vendorLineAmount(order, vendorId, shopId) {
  const lines = (order.items || []).filter(
    (item) =>
      vendorKeysMatch(item.vendorId, vendorId, shopId) ||
      vendorKeysMatch(item.shopId, vendorId, shopId)
  );
  if (!lines.length) return Number(order.totalAmount || order.subtotal || 0);
  return lines.reduce(
    (sum, item) =>
      sum + Number(item.lineTotal ?? Number(item.price || 0) * Number(item.quantity || 0)),
    0
  );
}

function cartDispatchForVendor(order, vendorId, shopId) {
  return (order.vendorDispatches || []).find(
    (row) =>
      vendorKeysMatch(row.vendorId, vendorId, shopId) ||
      vendorKeysMatch(row.shopId, vendorId, shopId)
  );
}

function cartOrderSentToVendor(order, vendorId, shopId) {
  if (!cartOrderBelongsToVendor(order, vendorId, shopId)) return false;
  const dispatches = order.vendorDispatches || [];
  if (!dispatches.length) return false;
  const dispatch = cartDispatchForVendor(order, vendorId, shopId);
  if (!dispatch) return false;
  return ['sent', 'acknowledged'].includes(String(dispatch.status || ''));
}

function vendorCartLines(order, vendorId, shopId) {
  return (order.items || []).filter(
    (item) =>
      vendorKeysMatch(item.vendorId, vendorId, shopId) ||
      vendorKeysMatch(item.shopId, vendorId, shopId)
  );
}

export default function VendorHomeManagePage() {
  const params = useParams();
  const vendorId = params?.id;

  const [activeTab, setActiveTab] = useState('overview');
  const [home, setHome] = useState(null);
  const [profile, setProfile] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');

  const [categoryName, setCategoryName] = useState('');
  const [productForm, setProductForm] = useState(() => emptyProductForm());
  const [editingProductId, setEditingProductId] = useState('');
  const [originalProductDetails, setOriginalProductDetails] = useState('');
  const [productPhotoFiles, setProductPhotoFiles] = useState([]);
  const [existingProductPhotos, setExistingProductPhotos] = useState([]);
  const [productPhotoPreviewUrls, setProductPhotoPreviewUrls] = useState([]);
  const [orders, setOrders] = useState([]);
  const [cartOrders, setCartOrders] = useState([]);
  const [returnRequests, setReturnRequests] = useState([]);
  const [enquiryOrders, setEnquiryOrders] = useState([]);
  const [overviewFilter, setOverviewFilter] = useState('total');
  const [overviewLoading, setOverviewLoading] = useState(false);
  const [earningsPeriod, setEarningsPeriod] = useState('today');
  const [earningsRow, setEarningsRow] = useState(null);
  const [earningsLoading, setEarningsLoading] = useState(false);
  const [catalogCategoryFilter, setCatalogCategoryFilter] = useState('all');
  const [orderForm, setOrderForm] = useState({
    customerName: '',
    note: '',
    deliveryFee: '0',
  });
  const [orderLines, setOrderLines] = useState([]);
  const [orderLineDraft, setOrderLineDraft] = useState({
    productId: '',
    quantity: '1',
  });
  const [orderEdits, setOrderEdits] = useState({});
  const refreshTick = useAdminRefreshTick();

  const REQUEST_REASON_STATUSES = [
    'cancelled',
    'return_requested',
    'exchange_requested',
  ];

  function orderStatusBadgeClass(status) {
    if (status === 'delivered') return 'badge badge-approved';
    if (status === 'out_for_delivery') return 'badge badge-pending';
    if (status === 'cancelled') return 'badge badge-rejected';
    if (status === 'returned' || status === 'exchanged') return 'badge badge-approved';
    if (status === 'return_requested' || status === 'exchange_requested') {
      return 'badge badge-pending';
    }
    return 'badge badge-pending';
  }

  function setOrderEdit(orderId, field, value) {
    setOrderEdits((prev) => ({
      ...prev,
      [orderId]: {
        status: orders.find((o) => o.id === orderId)?.status || 'new',
        closureReason: '',
        ...prev[orderId],
        [field]: value,
      },
    }));
  }

  async function saveOrderStatus(order) {
    setMessage('');
    setError('');
    const edit = orderEdits[order.id] || {
      status: order.status,
      closureReason: order.closureReason || '',
    };

    if (
      REQUEST_REASON_STATUSES.includes(edit.status) &&
      (!edit.closureReason || edit.closureReason.trim().length < 3)
    ) {
      setError('Reason is required for cancelled, return requested, or exchange requested');
      return;
    }

    try {
      await apiRequest(`/api/admin/vendors/${vendorId}/orders/${order.id}/status`, {
        method: 'PATCH',
        body: JSON.stringify({
          status: edit.status,
          closureReason: edit.closureReason?.trim() || undefined,
        }),
      });
      setMessage(`Order ${order.orderNumber} updated`);
      setOrderEdits((prev) => {
        const next = { ...prev };
        delete next[order.id];
        return next;
      });
      await loadOrders();
      await loadHome();
    } catch (err) {
      setError(err.message);
    }
  }

  async function loadHome() {
    if (!vendorId) return;
    setLoading(true);
    setError('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/home`);
      const data = result?.data || {};
      setHome(data);
      if (!productForm.categoryId && data.categories?.length) {
        setProductForm((prev) => ({
          ...prev,
          categoryId: data.categories[0].id,
        }));
      }
      if (!orderLineDraft.productId && data.products?.length) {
        setOrderLineDraft((prev) => ({
          ...prev,
          productId: data.products[0].id,
        }));
      }
      await loadOrders();
      await loadOverviewActivity();
      await loadProfile();
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  async function loadProfile() {
    if (!vendorId) return;
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/profile`);
      setProfile(result.data?.profile || null);
    } catch (_) {
      setProfile(null);
    }
  }

  useEffect(() => {
    loadHome();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [vendorId, refreshTick]);

  async function loadOrders() {
    if (!vendorId) return;
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/orders`);
      setOrders(result.data?.orders || []);
    } catch (_) {
      setOrders([]);
    }
  }

  async function loadOverviewActivity() {
    if (!vendorId) return;
    setOverviewLoading(true);
    try {
      const [cartResult, returnsResult, enquiryResult] = await Promise.all([
        customersApiRequest('/api/admin/cart-orders').catch(() => null),
        customersApiRequest('/api/admin/returns').catch(() => null),
        customersApiRequest('/api/admin/enquiry-orders').catch(() => null),
      ]);
      setCartOrders(cartResult?.data?.orders || []);
      setReturnRequests(returnsResult?.data?.requests || []);
      setEnquiryOrders(enquiryResult?.data?.orders || []);
    } catch (_) {
      setCartOrders([]);
      setReturnRequests([]);
      setEnquiryOrders([]);
    } finally {
      setOverviewLoading(false);
    }
  }

  async function loadEarnings(nextPeriod = earningsPeriod) {
    if (!vendorId) return;
    setEarningsLoading(true);
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/earnings?period=${encodeURIComponent(
          nextPeriod
        )}`
      );
      setEarningsRow(result.data?.vendor || null);
    } catch (_) {
      setEarningsRow(null);
    } finally {
      setEarningsLoading(false);
    }
  }

  useEffect(() => {
    if (activeTab !== 'earnings') return;
    loadEarnings(earningsPeriod);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [activeTab, earningsPeriod, vendorId, refreshTick]);

  async function addCategory(event) {
    event.preventDefault();
    setMessage('');
    setError('');
    try {
      await apiRequest(`/api/admin/vendors/${vendorId}/categories`, {
        method: 'POST',
        body: JSON.stringify({ name: categoryName }),
      });
      setCategoryName('');
      setMessage('Category added');
      await loadHome();
    } catch (err) {
      setError(err.message);
    }
  }

  async function removeCategory(categoryId) {
    setMessage('');
    setError('');
    try {
      await apiRequest(
        `/api/admin/vendors/${vendorId}/categories/${categoryId}`,
        { method: 'DELETE' }
      );
      setMessage('Category deleted');
      await loadHome();
    } catch (err) {
      setError(err.message);
    }
  }

  function clearProductPhotoPreviews() {
    setProductPhotoPreviewUrls((prev) => {
      prev.forEach((url) => URL.revokeObjectURL(url));
      return [];
    });
  }

  function resetProductForm(categoryId = '') {
    setEditingProductId('');
    setOriginalProductDetails('');
    setProductForm(emptyProductForm(categoryId));
    setProductPhotoFiles([]);
    setExistingProductPhotos([]);
    clearProductPhotoPreviews();
  }

  function startEditProduct(product) {
    const currentPhotos =
      Array.isArray(product.imageUrls) && product.imageUrls.length
        ? product.imageUrls.filter(Boolean)
        : product.imageUrl
          ? [product.imageUrl]
          : [];
    const listed = Number(product.price) || 0;
    const shopCategory =
      profile?.category || home?.shop?.category || '';
    const formProfile = productFormProfileForShop(shopCategory);
    const detailFields = parseProductDetails(formProfile, product.details || '');
    const rawSizes = Array.isArray(product.availableSizes) ? product.availableSizes : [];
    const rawSq = product.sizeQuantities && typeof product.sizeQuantities === 'object' ? product.sizeQuantities : {};
    const sizeKeys = Array.from(new Set([...rawSizes, ...Object.keys(rawSq)]));
    const sizeQuantities = {};
    sizeKeys.forEach((sz) => {
      sizeQuantities[sz] = rawSq[sz] !== undefined ? String(rawSq[sz]) : '';
    });

    setEditingProductId(product.id);
    setOriginalProductDetails(product.details || '');
    setProductForm({
      name: product.name || '',
      minPrice: String(
        product.minPrice ??
          Math.max(1, Math.round(listed * 0.8))
      ),
      price: String(product.price ?? ''),
      maxPrice: String(
        product.maxPrice ??
          Math.max(listed, Math.round(listed * 1.2))
      ),
      originalPrice:
        product.originalPrice == null ? '' : String(product.originalPrice),
      description: product.description || '',
      categoryId: product.categoryId || '',
      stockLeft:
        product.stockLeft == null ? '' : String(product.stockLeft),
      hasSizeRequirement: sizeKeys.length > 0,
      availableSizes: sizeKeys,
      sizeQuantities,
      customSizeInput: '',
      inStock: product.inStock !== false,
      ...detailFields,
    });
    setExistingProductPhotos(currentPhotos);
    setProductPhotoFiles([]);
    clearProductPhotoPreviews();
    setMessage('');
    setError('');
  }

  function onProductPhotosSelected(event) {
    const files = Array.from(event.target.files || []);
    const remainingSlots = Math.max(
      0,
      4 - existingProductPhotos.length - productPhotoFiles.length
    );
    if (remainingSlots <= 0) {
      setError('Maximum 4 product photos allowed');
      event.target.value = '';
      return;
    }

    const nextFiles = files.slice(0, remainingSlots);
    const nextPreviews = nextFiles.map((file) => URL.createObjectURL(file));
    setProductPhotoFiles((prev) => [...prev, ...nextFiles]);
    setProductPhotoPreviewUrls((prev) => [...prev, ...nextPreviews]);
    event.target.value = '';
  }

  function removeExistingProductPhoto(index) {
    setExistingProductPhotos((prev) => prev.filter((_, i) => i !== index));
  }

  function removeNewProductPhoto(index) {
    setProductPhotoPreviewUrls((prev) => {
      const url = prev[index];
      if (url) URL.revokeObjectURL(url);
      return prev.filter((_, i) => i !== index);
    });
    setProductPhotoFiles((prev) => prev.filter((_, i) => i !== index));
  }

  async function saveProduct(event) {
    event.preventDefault();
    setMessage('');
    setError('');

    const minPrice = Number(productForm.minPrice);
    const price = Number(productForm.price);
    const maxPrice = Number(productForm.maxPrice);
    if (
      !Number.isFinite(minPrice) ||
      !Number.isFinite(price) ||
      !Number.isFinite(maxPrice) ||
      minPrice < 1 ||
      price < 1 ||
      maxPrice < 1
    ) {
      setError('Enter minimum, average, and max prices (1 or more).');
      return;
    }
    if (minPrice > price) {
      setError('Minimum price cannot be greater than average price.');
      return;
    }
    if (maxPrice < price) {
      setError('Maximum price cannot be less than average price.');
      return;
    }

    const shopCategory = profile?.category || home?.shop?.category || '';
    const formProfile = productFormProfileForShop(shopCategory);
    const builtDetails = buildProductDetailsLine(formProfile, productForm).trim();
    const details =
      builtDetails || String(originalProductDetails || '').trim();

    const formData = new FormData();
    formData.append('name', productForm.name);
    formData.append('minPrice', String(minPrice));
    formData.append('price', String(price));
    formData.append('maxPrice', String(maxPrice));
    formData.append('originalPrice', String(productForm.originalPrice || '').trim());
    formData.append('description', productForm.description || '');
    formData.append('details', details);
    formData.append('categoryId', productForm.categoryId);
    formData.append('inStock', String(productForm.inStock));
    if (productForm.hasSizeRequirement && productForm.availableSizes.length > 0) {
      const sqToSend = {};
      let calcStock = 0;
      productForm.availableSizes.forEach((sz) => {
        const val = productForm.sizeQuantities[sz];
        const num = val !== '' && val !== undefined && !isNaN(val) ? Number(val) : 0;
        sqToSend[sz] = num;
        calcStock += num;
      });
      formData.append('availableSizes', JSON.stringify(productForm.availableSizes));
      formData.append('sizeQuantities', JSON.stringify(sqToSend));
      formData.append('stockLeft', String(productForm.stockLeft !== '' ? productForm.stockLeft : calcStock));
    } else {
      formData.append('availableSizes', JSON.stringify([]));
      formData.append('sizeQuantities', JSON.stringify({}));
      if (String(productForm.stockLeft).trim() !== '') {
        formData.append('stockLeft', String(productForm.stockLeft));
      }
    }
    formData.append('keepImageUrls', JSON.stringify(existingProductPhotos));
    productPhotoFiles.forEach((file) => {
      formData.append('productPhotos', file);
    });

    try {
      if (editingProductId) {
        await apiMultipart(
          `/api/admin/vendors/${vendorId}/products/${editingProductId}`,
          {
            method: 'PATCH',
            formData,
          }
        );
        setMessage('Product updated');
      } else {
        await apiMultipart(`/api/admin/vendors/${vendorId}/products`, {
        method: 'POST',
          formData,
        });
        setMessage('Product added to vendor catalog');
      }
      resetProductForm(productForm.categoryId);
      await loadHome();
    } catch (err) {
      setError(err.message || 'Could not save product');
    }
  }

  async function removeProduct(productId) {
    setMessage('');
    setError('');
    try {
      await apiRequest(
        `/api/admin/vendors/${vendorId}/products/${productId}`,
        { method: 'DELETE' }
      );
      if (editingProductId === productId) {
        resetProductForm(productForm.categoryId);
      }
      setMessage('Product deleted');
      await loadHome();
    } catch (err) {
      setError(err.message);
    }
  }

  function addOrderLine(event) {
    event.preventDefault();
    if (!orderLineDraft.productId) return;

    const product = (home?.products || []).find(
      (item) => item.id === orderLineDraft.productId
    );
    if (!product) return;

    const quantity = Math.max(1, Number(orderLineDraft.quantity) || 1);
    setOrderLines((prev) => {
      const existingIndex = prev.findIndex(
        (line) => line.productId === orderLineDraft.productId
      );
      if (existingIndex >= 0) {
        const next = [...prev];
        next[existingIndex] = {
          ...next[existingIndex],
          quantity: next[existingIndex].quantity + quantity,
        };
        return next;
      }
      return [
        ...prev,
        {
          productId: product.id,
          name: product.name,
          price: product.price,
          quantity,
        },
      ];
    });
    setOrderLineDraft((prev) => ({ ...prev, quantity: '1' }));
  }

  function removeOrderLine(productId) {
    setOrderLines((prev) => prev.filter((line) => line.productId !== productId));
  }

  const orderPreviewTotal =
    orderLines.reduce(
      (sum, line) => sum + Number(line.price || 0) * Number(line.quantity || 0),
      0
    ) + Math.max(0, Number(orderForm.deliveryFee) || 0);

  async function addOrder(event) {
    event.preventDefault();
    setMessage('');
    setError('');
    if (home?.billing?.canReceiveNewOrders === false) {
      setError(
        home.billing.ordersBlockedReason ||
          'This vendor cannot receive new orders until subscription is active.'
      );
      return;
    }
    try {
      if (orderLines.length === 0) {
        throw new Error('Add at least one product to the order');
      }

      await apiRequest(`/api/admin/vendors/${vendorId}/orders`, {
        method: 'POST',
        body: JSON.stringify({
          customerName: orderForm.customerName || undefined,
          note: orderForm.note || undefined,
          deliveryFee: Number(orderForm.deliveryFee) || 0,
          status: 'new',
          items: orderLines.map((line) => ({
            productId: line.productId,
            quantity: line.quantity,
          })),
        }),
      });
      setOrderLines([]);
      setOrderForm({ customerName: '', note: '', deliveryFee: '0' });
      setMessage('Order sent — it will appear on the vendor Orders screen');
      await loadHome();
      await loadOrders();
    } catch (err) {
      setError(err.message);
    }
  }

  const displayProfile = profile || home?.shop;
  const shopId = displayProfile?.shopId || home?.shop?.shopId || '';

  const overviewLists = useMemo(() => {
    const vendorCartOrders = cartOrders.filter((order) =>
      cartOrderBelongsToVendor(order, vendorId, shopId)
    );
    const vendorReturns = returnRequests.filter((row) =>
      returnBelongsToVendor(row, vendorId, shopId)
    );

    const cartRows = vendorCartOrders.map((order) => ({
      id: `cart-${order.id}`,
      kind: 'Cart',
      href: '/cart-orders',
      number: order.orderNumber || order.id,
      customer: order.customerName || 'Customer',
      mobile: order.customerMobile || '',
      amount: vendorLineAmount(order, vendorId, shopId),
      status: order.status,
      date: order.createdAt,
      detail: `${(order.items || []).filter(
        (item) =>
          vendorKeysMatch(item.vendorId, vendorId, shopId) ||
          vendorKeysMatch(item.shopId, vendorId, shopId)
      ).length || order.items?.length || 0} item(s)`,
    }));

    const vendorRows = orders.map((order) => ({
      id: `vendor-${order.id}`,
      kind: 'Vendor app',
      href: null,
      number: order.orderNumber || order.id,
      customer: order.customerName || 'Customer',
      mobile: order.customerMobile || '',
      amount: Number(order.totalAmount || 0),
      status: order.status,
      date: order.createdAt,
      detail: `${order.items?.length ?? 0} item(s)`,
    }));

    const returnRows = vendorReturns.map((row) => ({
      id: `return-${row.id}`,
      kind: row.type === 'exchange' ? 'Exchange' : row.type === 'refund' ? 'Refund' : 'Return',
      href: '/returns',
      number: row.requestNumber || row.orderNumber || row.id,
      customer: row.customerName || 'Customer',
      mobile: row.customerMobile || '',
      amount: Number(row.refundAmountInr || row.totalAmount || 0),
      status: row.status,
      date: row.createdAt,
      detail: row.orderNumber ? `Order ${row.orderNumber}` : statusText(row.type || 'return'),
      returnType: row.type || 'pending',
    }));

    const vendorMobiles = new Set(
      vendorCartOrders
        .map((order) => String(order.customerMobile || '').replace(/\D/g, ''))
        .filter((mobile) => mobile.length >= 10)
    );

    const enquiryRows = enquiryOrders
      .filter((order) => {
        const productName = String(order.productName || '').trim().toLowerCase();
        const mobile = String(order.customerMobile || '').replace(/\D/g, '');
        const productMatch =
          !!productName &&
          (home?.products || []).some(
            (product) =>
              String(product.name || '').trim().toLowerCase() === productName
          );
        const mobileMatch = mobile.length >= 10 && vendorMobiles.has(mobile);
        return productMatch || mobileMatch;
      })
      .map((order) => ({
        id: `enquiry-${order.id}`,
        kind: 'Enquiry',
        href: '/enquiry-orders',
        number: order.orderNumber || order.id,
        customer: order.customerName || 'Customer',
        mobile: order.customerMobile || '',
        amount: Number(order.lineTotal || order.price || 0),
        status: order.status,
        date: order.createdAt,
        detail: order.productName || 'Enquiry product',
      }));

    // Prefer cart rows for total; include vendor-app-only orders not already mirrored by cart number
    const cartNumbers = new Set(
      cartRows.map((row) => String(row.number || '').toUpperCase()).filter(Boolean)
    );
    const vendorOnlyRows = vendorRows.filter(
      (row) => !cartNumbers.has(String(row.number || '').toUpperCase())
    );

    const total = [...cartRows, ...vendorOnlyRows].sort(
      (a, b) => new Date(b.date || 0) - new Date(a.date || 0)
    );

    const cancelled = total.filter((row) => row.status === 'cancelled');

    const returned = [
      ...total.filter((row) =>
        ['returned', 'return_requested'].includes(String(row.status || ''))
      ),
      ...returnRows.filter((row) => {
        if (row.returnType === 'exchange' || row.returnType === 'refund') return false;
        if (row.status === 'refunded' || row.status === 'exchanged') return false;
        if (String(row.status || '').startsWith('exchange_')) return false;
        return true;
      }),
    ].sort((a, b) => new Date(b.date || 0) - new Date(a.date || 0));

    const refund = [
      ...returnRows.filter(
        (row) =>
          row.returnType === 'refund' ||
          row.status === 'refunded' ||
          ['return_pay_pending', 'return_pay_review'].includes(row.status)
      ),
    ].sort((a, b) => new Date(b.date || 0) - new Date(a.date || 0));

    const exchange = [
      ...total.filter((row) =>
        ['exchanged', 'exchange_requested'].includes(String(row.status || ''))
      ),
      ...returnRows.filter(
        (row) =>
          row.returnType === 'exchange' ||
          row.status === 'exchanged' ||
          String(row.status || '').startsWith('exchange_')
      ),
    ].sort((a, b) => new Date(b.date || 0) - new Date(a.date || 0));

    return {
      total,
      cancelled,
      returned,
      refund,
      exchange,
      enquiry: enquiryRows,
    };
  }, [
    cartOrders,
    returnRequests,
    enquiryOrders,
    orders,
    vendorId,
    shopId,
    home?.products,
  ]);

  const overviewFilterOptions = useMemo(() => {
    return OVERVIEW_ORDER_FILTERS.filter((option) => {
      if (option.value === 'enquiry') return overviewLists.enquiry.length > 0;
      return true;
    }).map((option) => ({
      ...option,
      label: `${option.label} (${overviewLists[option.value]?.length || 0})`,
    }));
  }, [overviewLists]);

  const overviewVisibleRows = overviewLists[overviewFilter] || [];

  useEffect(() => {
    if (overviewFilter === 'enquiry' && overviewLists.enquiry.length === 0) {
      setOverviewFilter('total');
    }
  }, [overviewFilter, overviewLists.enquiry.length]);

  const catalogCategories = home?.categories || [];
  const catalogProducts = home?.products || [];
  const catalogInStock = catalogProducts.filter((p) => p.inStock).length;
  const shopBusinessCategory =
    displayProfile?.category || home?.shop?.category || '';
  const productFormProfile = productFormProfileForShop(shopBusinessCategory);

  const sentCartOrders = useMemo(() => {
    return cartOrders
      .filter((order) => cartOrderSentToVendor(order, vendorId, shopId))
      .sort((a, b) => new Date(b.createdAt || 0) - new Date(a.createdAt || 0));
  }, [cartOrders, vendorId, shopId]);

  const ordersSentList = useMemo(() => {
    const cartRows = sentCartOrders.map((order) => {
      const lines = vendorCartLines(order, vendorId, shopId);
      const dispatch = cartDispatchForVendor(order, vendorId, shopId);
      return {
        key: `cart-${order.id}`,
        source: 'cart',
        id: order.id,
        orderNumber: order.orderNumber || order.id,
        itemCount: lines.length || order.items?.length || 0,
        amount: vendorLineAmount(order, vendorId, shopId),
        status: order.status,
        createdAt: order.createdAt,
        customerName: order.customerName || 'Customer',
        sentAt: dispatch?.sentAt || null,
        href: '/cart-orders',
      };
    });

    const vendorRows = orders.map((order) => ({
      key: `vendor-${order.id}`,
      source: 'vendor',
      id: order.id,
      orderNumber: order.orderNumber || order.id,
      itemCount: order.items?.length ?? 0,
      amount: Number(order.totalAmount || 0),
      status: order.status,
      createdAt: order.createdAt,
      customerName: order.customerName || 'Customer',
      closureReason: order.closureReason || '',
      raw: order,
    }));

    return [...cartRows, ...vendorRows].sort(
      (a, b) => new Date(b.createdAt || 0) - new Date(a.createdAt || 0)
    );
  }, [sentCartOrders, orders, vendorId, shopId]);

  const ordersActive = ordersSentList.filter(
    (o) => !['delivered', 'cancelled', 'returned', 'exchanged'].includes(o.status)
  ).length;

  const catalogCategoryOptions = useMemo(() => {
    const fromCategories = catalogCategories.map((category) => ({
      value: String(category.id || category.name),
      label: category.name,
    }));
    const known = new Set(fromCategories.map((row) => row.value));
    const extras = [];
    for (const product of catalogProducts) {
      const key = String(product.categoryId || product.categoryName || '').trim();
      if (!key || known.has(key)) continue;
      known.add(key);
      extras.push({
        value: key,
        label: product.categoryName || 'Uncategorized',
      });
    }
    return [{ value: 'all', label: 'All categories' }, ...fromCategories, ...extras];
  }, [catalogCategories, catalogProducts]);

  const visibleCatalogProducts = useMemo(() => {
    const filtered =
      catalogCategoryFilter === 'all'
        ? catalogProducts
        : catalogProducts.filter((product) => {
            const categoryId = String(product.categoryId || '').trim();
            const categoryName = String(product.categoryName || '').trim();
  return (
              categoryId === catalogCategoryFilter ||
              categoryName === catalogCategoryFilter
            );
          });

    return [...filtered].sort((a, b) => {
      const catA = String(a.categoryName || '').localeCompare(
        String(b.categoryName || ''),
        'en',
        { sensitivity: 'base' }
      );
      if (catA !== 0) return catA;
      return String(a.name || '').localeCompare(String(b.name || ''), 'en', {
        sensitivity: 'base',
      });
    });
  }, [catalogProducts, catalogCategoryFilter]);

  useEffect(() => {
    if (
      catalogCategoryFilter !== 'all' &&
      !catalogCategoryOptions.some((opt) => opt.value === catalogCategoryFilter)
    ) {
      setCatalogCategoryFilter('all');
    }
  }, [catalogCategoryFilter, catalogCategoryOptions]);

  return (
    <div className="vendor-detail-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}

      {loading && !home ? (
        <div className="loading-inline">
          <span className="btn-spinner" />
          Loading vendor home data...
        </div>
      ) : home ? (
        <>
          <div className="vendor-detail-tabs">
            {TABS.map((tab) => (
              <button
                key={tab.id}
                type="button"
                className={`vendor-detail-tab${activeTab === tab.id ? ' active' : ''}`}
                onClick={() => setActiveTab(tab.id)}
              >
                {tab.label}
              </button>
            ))}
            <PremiumButton
              label={loading ? 'Loading...' : 'Refresh'}
              variant="ghost"
              showArrow={false}
              onClick={loadHome}
              disabled={loading}
              compact
            />
          </div>

          {activeTab === 'overview' ? (
            <>
              {displayProfile ? (
            <StaggeredEntrance index={0}>
                  <div className="card vendor-overview-card compact">
                    <div className="vendor-overview-body">
                  <div className="vendor-overview-main">
                    <div className="vendor-overview-avatar">
                          {(displayProfile.shopName || '?').charAt(0).toUpperCase()}
                    </div>
                    <div>
                      <h2 className="heading-serif heading-serif-md" style={{ margin: 0 }}>
                            {displayProfile.shopName}
                      </h2>
                          <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                            {displayProfile.shopTagline}
                          </p>
                          <div style={{ marginTop: 8, display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                            <span className={statusBadgeClass(displayProfile.status)}>
                              {displayProfile.status}
                            </span>
                        <span className="badge badge-pending">
                              {planLabel(displayProfile.subscriptionPlan)} Plan
                        </span>
                      </div>
                    </div>
                  </div>
                      <dl className="vendor-overview-meta compact">
                    <div>
                      <dt>Shop ID</dt>
                          <dd>{displayProfile.shopId}</dd>
                    </div>
                    <div>
                      <dt>Owner</dt>
                          <dd>{displayProfile.ownerName}</dd>
                    </div>
                    <div>
                      <dt>Mobile</dt>
                          <dd>{displayProfile.mobile}</dd>
                    </div>
                    <div>
                      <dt>Location</dt>
                          <dd>
                            {displayProfile.market}
                            {displayProfile.location ? ` — ${displayProfile.location}` : ''}
                          </dd>
                    </div>
                    <div>
                      <dt>Shop category</dt>
                          <dd>{displayProfile.category}</dd>
                    </div>
                  </dl>
                </div>
              </div>
            </StaggeredEntrance>
          ) : null}

              <StaggeredEntrance index={1}>
                <div className="card compact" style={{ marginTop: 12 }}>
                  <div
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      gap: 16,
                      flexWrap: 'wrap',
                      alignItems: 'flex-start',
                    }}
                  >
                    <div style={{ flex: 1, minWidth: 220 }}>
                      <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>
                        Payment QR & UTR ID
                      </h3>
                      <p className="muted" style={{ margin: 0, fontSize: 12 }}>
                        Upload / replace payment QR image and UTR ID anytime.
                      </p>
                      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 12 }}>
                        <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                          {profile?.paymentQrUrl ? 'Replace QR' : 'Upload payment QR'}
            <input
                            type="file"
                            accept="image/jpeg,image/png,image/webp"
                            hidden
                            onChange={async (event) => {
                              const file = event.target.files?.[0];
                              if (!file) return;
                              setError('');
                              setMessage('');
                              try {
                                const body = new FormData();
                                body.append('paymentQr', file);
                                await apiMultipart(
                                  `/api/admin/vendors/${vendorId}/profile/payment-qr`,
                                  { method: 'PATCH', formData: body }
                                );
                                setMessage('Payment QR uploaded — can be replaced anytime');
                                await loadProfile();
                              } catch (err) {
                                setError(err.message);
                              } finally {
                                event.target.value = '';
                              }
                            }}
                          />
            </label>
                        {profile?.paymentQrUrl ? (
                          <PremiumButton
                            label="Remove QR"
                            variant="danger"
                            showArrow={false}
                            compact
                            type="button"
                            onClick={async () => {
                              setError('');
                              setMessage('');
                              try {
                                await apiRequest(
                                  `/api/admin/vendors/${vendorId}/profile/payment-qr`,
                                  { method: 'DELETE' }
                                );
                                setMessage('Payment QR removed');
                                await loadProfile();
                              } catch (err) {
                                setError(err.message);
                              }
                            }}
                          />
                        ) : null}
                        <PremiumButton
                          label="Open Profile tab"
                          variant="ghost"
                          showArrow={false}
                          compact
                          type="button"
                          onClick={() => setActiveTab('profile')}
                        />
                      </div>

                      <div style={{ marginTop: 14 }}>
                        <label className="label-caps">UTR ID</label>
            <input
              className="input"
                          type="text"
                          placeholder="e.g. transaction / UTR reference"
                          value={profile?.paymentUtrId || ''}
                          onChange={(e) =>
                            setProfile((prev) =>
                              prev
                                ? { ...prev, paymentUtrId: e.target.value }
                                : { paymentUtrId: e.target.value }
                            )
                          }
                          style={{ marginTop: 6, marginBottom: 8, width: '100%', maxWidth: 360 }}
                        />
                        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                          <PremiumButton
                            label={
                              profile?.paymentUtrId &&
                              String(profile.paymentUtrId).trim().length > 0
                                ? 'Save / Replace UTR ID'
                                : 'Save UTR ID'
                            }
                            showArrow={false}
                            compact
                            type="button"
                            onClick={async () => {
                              setError('');
                              setMessage('');
                              try {
                                await apiRequest(
                                  `/api/admin/vendors/${vendorId}/profile`,
                                  {
                                    method: 'PATCH',
                                    body: JSON.stringify({
                                      paymentUtrId: String(
                                        profile?.paymentUtrId || ''
                                      ).trim(),
                                    }),
                                  }
                                );
                                setMessage('UTR ID saved — can be replaced anytime');
                                await loadProfile();
                              } catch (err) {
                                setError(err.message);
                              }
                            }}
                          />
                          {profile?.paymentUtrId ? (
                            <PremiumButton
                              label="Clear UTR"
                              variant="ghost"
                              showArrow={false}
                              compact
                              type="button"
                              onClick={async () => {
                                setError('');
                                setMessage('');
                                try {
                                  await apiRequest(
                                    `/api/admin/vendors/${vendorId}/profile`,
                                    {
                                      method: 'PATCH',
                                      body: JSON.stringify({ paymentUtrId: '' }),
                                    }
                                  );
                                  setMessage('UTR ID cleared');
                                  await loadProfile();
                                } catch (err) {
                                  setError(err.message);
                                }
                              }}
                            />
                          ) : null}
                        </div>
                      </div>
                    </div>
                    <div>
                      {resolveMediaUrl(profile?.paymentQrUrl) ? (
                        <a
                          href={resolveMediaUrl(profile.paymentQrUrl)}
                          target="_blank"
                          rel="noreferrer"
                        >
                          {/* eslint-disable-next-line @next/next/no-img-element */}
                          <img
                            src={resolveMediaUrl(profile.paymentQrUrl)}
                            alt="Payment QR"
                            style={{
                              width: 120,
                              height: 120,
                              objectFit: 'contain',
                              borderRadius: 14,
                              background: '#fff',
                              border: '1px solid var(--border)',
                            }}
                          />
                        </a>
                      ) : (
                        <div
                          style={{
                            width: 120,
                            height: 120,
                            borderRadius: 14,
                            border: '1px dashed var(--border)',
                            display: 'grid',
                            placeItems: 'center',
                            color: 'var(--muted)',
                            fontSize: 12,
                            textAlign: 'center',
                            padding: 10,
                          }}
                        >
                          No QR yet
                        </div>
                      )}
                    </div>
                  </div>
                </div>
          </StaggeredEntrance>

              <StaggeredEntrance index={6}>
                <div className="shop-panel shop-overview-orders">
                  <div className="shop-panel-head">
                    <h3>Shop orders</h3>
                    <p>
                      Cart, returns, refunds, exchanges
                      {overviewLists.enquiry.length
                        ? ', and matched enquiry orders'
                        : ''}{' '}
                      for this shop.
                    </p>
                  </div>

                  <div className="shop-overview-toolbar">
                    <FilterChips
                      options={overviewFilterOptions}
                      value={
                        overviewFilterOptions.some((opt) => opt.value === overviewFilter)
                          ? overviewFilter
                          : 'total'
                      }
                      onChange={setOverviewFilter}
                    />
                    <span className="shop-overview-count">
                      {overviewLoading
                        ? 'Loading…'
                        : `${overviewVisibleRows.length} record${
                            overviewVisibleRows.length === 1 ? '' : 's'
                          }`}
                    </span>
                  </div>

                  {overviewLoading ? (
                    <div className="shop-empty">Loading shop orders…</div>
                  ) : overviewVisibleRows.length === 0 ? (
                    <div className="shop-empty">
                      No {overviewFilter === 'total' ? '' : `${overviewFilter} `}
                      orders for this shop yet.
                    </div>
                  ) : (
                    <div className="shop-overview-list">
                      {overviewVisibleRows.map((row) => (
                        <div key={row.id} className="shop-overview-row">
                          <div className="shop-overview-row-main">
                            <div className="shop-overview-row-title">
                              <strong>{row.number}</strong>
                              <span className="shop-overview-kind">{row.kind}</span>
                              <span className="badge badge-pending">
                                {statusText(row.status)}
                              </span>
                            </div>
                            <div className="shop-overview-row-meta">
                              <span>{row.customer}</span>
                              {row.mobile ? <span>{row.mobile}</span> : null}
                              <span>{row.detail}</span>
                              <span>{formatOverviewDate(row.date)}</span>
                            </div>
                          </div>
                          <div className="shop-overview-row-side">
                            <strong>{formatOverviewMoney(row.amount)}</strong>
                            {row.href ? (
                              <Link href={row.href} className="btn btn-ghost btn-compact">
                                Open
                              </Link>
                            ) : (
                              <button
                                type="button"
                                className="btn btn-ghost btn-compact"
                                onClick={() => setActiveTab('orders')}
                              >
                                Orders tab
                              </button>
                            )}
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </StaggeredEntrance>
            </>
          ) : null}

          {activeTab === 'catalog' ? (
            <div className="shop-tab shop-tab-catalog">
              <div className="shop-tab-summary">
                <div className="shop-tab-summary-card is-primary">
                  <span>Categories</span>
                  <strong>{catalogCategories.length}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Products</span>
                  <strong>{catalogProducts.length}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>In stock</span>
                  <strong>{catalogInStock}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Out of stock</span>
                  <strong>{Math.max(0, catalogProducts.length - catalogInStock)}</strong>
                </div>
              </div>

              <div className="shop-tab-grid">
                <form className="shop-panel" onSubmit={addCategory}>
                  <div className="shop-panel-head">
                    <h3>Categories</h3>
                    <p>Group products for the vendor catalog.</p>
                  </div>
                  <div className="shop-inline-form">
              <input
                className="input"
                placeholder="e.g. Kurtas"
                value={categoryName}
                onChange={(e) => setCategoryName(e.target.value)}
                required
              />
                    <PremiumButton label="Add" type="submit" compact />
                  </div>
                  <div className="shop-category-list">
                    {catalogCategories.length === 0 ? (
                      <p className="muted shop-empty-note">No categories yet.</p>
                    ) : (
                      catalogCategories.map((category) => (
                        <div key={category.id} className="shop-category-row">
                    <span>{category.name}</span>
                    <PremiumButton
                      label="Delete"
                      variant="danger"
                      showArrow={false}
                      compact
                      type="button"
                      onClick={() => removeCategory(category.id)}
                    />
                  </div>
                      ))
                    )}
              </div>
            </form>

                <form className="shop-panel" onSubmit={saveProduct}>
                  <div className="shop-panel-head">
                    <h3>{editingProductId ? 'Edit product' : 'Add product'}</h3>
                    <p>
                      Same fields as vendor app
                      {shopBusinessCategory
                        ? ` · ${shopBusinessCategory}`
                        : ''}
                      .
                    </p>
                  </div>
                  <div className="shop-form-grid">
                    <label>
                      <span>Name</span>
                      <input
                        className="input"
                        value={productForm.name}
                        placeholder={productNameHint(productFormProfile)}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            name: e.target.value,
                          }))
                        }
                        required
                      />
                    </label>
                    <label>
                      <span>Category</span>
                      <select
                        className="input"
                        value={productForm.categoryId}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            categoryId: e.target.value,
                          }))
                        }
                        required
                      >
                        <option value="">Select category</option>
                        {catalogCategories.map((category) => (
                          <option key={category.id} value={category.id}>
                            {category.name}
                          </option>
                        ))}
                      </select>
                  </label>
                    <label>
                      <span>Minimum price (₹)</span>
                  <input
                    className="input"
                        type="number"
                        min="1"
                        value={productForm.minPrice}
                    onChange={(e) =>
                          setProductForm((prev) => ({
                        ...prev,
                            minPrice: e.target.value,
                      }))
                    }
                        required
                  />
                  </label>
                    <label>
                      <span>Average / listed price (₹)</span>
                  <input
                    className="input"
                    type="number"
                        min="1"
                        value={productForm.price}
                    onChange={(e) =>
                          setProductForm((prev) => ({
                        ...prev,
                            price: e.target.value,
                          }))
                        }
                        required
                      />
              </label>
                    <label>
                      <span>Maximum price (₹)</span>
                      <input
                className="input"
                        type="number"
                        min="1"
                        value={productForm.maxPrice}
                onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            maxPrice: e.target.value,
                          }))
                        }
                        required
                      />
                    </label>
                    <label className="shop-field-admin-only">
                      <span>Original price (₹) · admin only</span>
                      <input
                        className="input"
                        type="number"
                        min="0"
                        value={productForm.originalPrice}
                        placeholder="Actual / cost price for your records"
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            originalPrice: e.target.value,
                          }))
                        }
                      />
                    </label>
                    <label>
                      <span>Overall Stock quantity (Auto-calculated if size quantities are filled)</span>
                      <input
                        className="input"
                        type="number"
                        min="0"
                        value={productForm.stockLeft}
                        placeholder="e.g. 12"
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            stockLeft: e.target.value,
                          }))
                        }
                      />
                    </label>
                  </div>

                  {/* Available Sizes & Size Quantities Section */}
                  <div className="shop-panel" style={{ marginTop: 16, padding: '16px', background: '#f8fafc', borderRadius: '8px', border: '1px solid #e2e8f0' }}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 12 }}>
                      <div>
                        <strong style={{ fontSize: '15px', color: '#1e293b' }}>Size Requirement & Quantity per Size</strong>
                        <p className="muted" style={{ margin: '2px 0 0', fontSize: '12px' }}>Enable if product requires size options (Apparel, Shoes, Jewelry, etc.)</p>
                      </div>
                      <label style={{ display: 'flex', alignItems: 'center', gap: '8px', cursor: 'pointer' }}>
                        <input
                          type="checkbox"
                          checked={productForm.hasSizeRequirement}
                          onChange={(e) =>
                            setProductForm((prev) => ({
                              ...prev,
                              hasSizeRequirement: e.target.checked,
                            }))
                          }
                        />
                        <span style={{ fontWeight: 600, fontSize: '14px' }}>Requires Size</span>
                      </label>
                    </div>

                    {productForm.hasSizeRequirement && (
                      <div>
                        <div style={{ marginBottom: 12 }}>
                          <span className="muted" style={{ display: 'block', fontSize: '12px', marginBottom: 6 }}>Select Available Sizes:</span>
                          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px' }}>
                            {SIZE_PRESETS.map((sz) => {
                              const isSelected = productForm.availableSizes.includes(sz);
                              return (
                                <button
                                  type="button"
                                  key={sz}
                                  onClick={() => {
                                    setProductForm((prev) => {
                                      const curSizes = [...prev.availableSizes];
                                      const curSq = { ...prev.sizeQuantities };
                                      if (isSelected) {
                                        const idx = curSizes.indexOf(sz);
                                        if (idx > -1) curSizes.splice(idx, 1);
                                        delete curSq[sz];
                                      } else {
                                        curSizes.push(sz);
                                        curSq[sz] = curSq[sz] || '0';
                                      }
                                      let totalStock = 0;
                                      Object.values(curSq).forEach((val) => {
                                        totalStock += Number(val || 0);
                                      });
                                      return {
                                        ...prev,
                                        availableSizes: curSizes,
                                        sizeQuantities: curSq,
                                        stockLeft: String(totalStock),
                                      };
                                    });
                                  }}
                                  style={{
                                    padding: '4px 10px',
                                    borderRadius: '16px',
                                    border: isSelected ? '1px solid #2563eb' : '1px solid #cbd5e1',
                                    background: isSelected ? '#eff6ff' : '#ffffff',
                                    color: isSelected ? '#1d4ed8' : '#475569',
                                    fontWeight: isSelected ? '600' : '400',
                                    fontSize: '13px',
                                    cursor: 'pointer',
                                  }}
                                >
                                  {sz} {isSelected ? '✓' : '+'}
                                </button>
                              );
                            })}
                          </div>
                        </div>

                        {/* Custom Size Input */}
                        <div style={{ display: 'flex', gap: '8px', marginBottom: 16 }}>
                          <input
                            className="input"
                            style={{ flex: 1, padding: '6px 12px', fontSize: '13px' }}
                            type="text"
                            placeholder="Add custom size (e.g. 42, UK 9, Custom)"
                            value={productForm.customSizeInput || ''}
                            onChange={(e) => setProductForm((prev) => ({ ...prev, customSizeInput: e.target.value }))}
                          />
                          <button
                            type="button"
                            className="btn btn-secondary"
                            style={{ padding: '6px 12px', fontSize: '13px' }}
                            onClick={() => {
                              const sz = (productForm.customSizeInput || '').trim();
                              if (sz && !productForm.availableSizes.includes(sz)) {
                                setProductForm((prev) => ({
                                  ...prev,
                                  availableSizes: [...prev.availableSizes, sz],
                                  sizeQuantities: { ...prev.sizeQuantities, [sz]: '0' },
                                  customSizeInput: '',
                                }));
                              }
                            }}
                          >
                            + Add Size
                          </button>
                        </div>

                        {/* Size Quantities Inputs */}
                        {productForm.availableSizes.length > 0 ? (
                          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(140px, 1fr))', gap: '10px' }}>
                            {productForm.availableSizes.map((sz) => (
                              <div key={sz} style={{ background: '#ffffff', padding: '8px', borderRadius: '6px', border: '1px solid #e2e8f0' }}>
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
                                  <strong style={{ fontSize: '13px', color: '#0f172a' }}>Size {sz}</strong>
                                  <button
                                    type="button"
                                    onClick={() => {
                                      setProductForm((prev) => {
                                        const curSizes = prev.availableSizes.filter((s) => s !== sz);
                                        const curSq = { ...prev.sizeQuantities };
                                        delete curSq[sz];
                                        let totalStock = 0;
                                        Object.values(curSq).forEach((val) => {
                                          totalStock += Number(val || 0);
                                        });
                                        return {
                                          ...prev,
                                          availableSizes: curSizes,
                                          sizeQuantities: curSq,
                                          stockLeft: String(totalStock),
                                        };
                                      });
                                    }}
                                    style={{ border: 'none', background: 'none', color: '#ef4444', cursor: 'pointer', fontSize: '12px' }}
                                  >
                                    ✕
                                  </button>
                                </div>
                                <label style={{ display: 'block' }}>
                                  <span style={{ fontSize: '11px', color: '#64748b' }}>Available Qty:</span>
                                  <input
                                    type="number"
                                    min="0"
                                    className="input"
                                    style={{ padding: '4px 8px', fontSize: '13px', marginTop: '2px' }}
                                    value={productForm.sizeQuantities[sz] !== undefined ? productForm.sizeQuantities[sz] : ''}
                                    onChange={(e) => {
                                      const val = e.target.value;
                                      setProductForm((prev) => {
                                        const curSq = { ...prev.sizeQuantities, [sz]: val };
                                        let totalStock = 0;
                                        Object.values(curSq).forEach((v) => {
                                          totalStock += Number(v || 0);
                                        });
                                        return {
                                          ...prev,
                                          sizeQuantities: curSq,
                                          stockLeft: String(totalStock),
                                        };
                                      });
                                    }}
                                    placeholder="Qty"
                                  />
                                </label>
                              </div>
                            ))}
                          </div>
                        ) : (
                          <p className="muted" style={{ fontSize: '12px' }}>No sizes selected yet. Select chips above or enter a custom size.</p>
                        )}
                      </div>
                    )}
                  </div>
                  <p className="muted shop-help">
                    Min ≤ average ≤ max. Average is the customer cart price;
                    min/max drive the bargain range. Original price is internal
                    — not shown in customer or vendor apps.
                  </p>

                  <div className="shop-panel-head" style={{ marginTop: 12 }}>
                    <h3>{productDetailsSectionTitle(productFormProfile)}</h3>
                    <p>Category-specific fields (same as vendor app).</p>
                </div>
                  <div className="shop-form-grid">
                    {productFormProfile === 'apparel' ? (
                      <>
                        <label>
                          <span>Product type</span>
                  <select
                    className="input"
                            value={productForm.apparelType}
                    onChange={(e) =>
                              setProductForm((prev) => ({
                        ...prev,
                                apparelType: e.target.value,
                      }))
                    }
                  >
                            <option value="">Select type</option>
                            {APPAREL_TYPES.map((item) => (
                              <option key={item} value={item}>
                                {item}
                      </option>
                    ))}
                  </select>
                        </label>
                        <label>
                          <span>Size / variant</span>
                  <input
                    className="input"
                            value={productForm.size}
                            placeholder="e.g. M, 38, Free size"
                    onChange={(e) =>
                              setProductForm((prev) => ({
                        ...prev,
                                size: e.target.value,
                      }))
                    }
                  />
                        </label>
                        <label>
                          <span>Color</span>
                          <input
                            className="input"
                            value={productForm.color}
                            placeholder="e.g. White, Pink"
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                color: e.target.value,
                              }))
                            }
                          />
                        </label>
                      </>
                    ) : null}

                    {productFormProfile === 'jewelry' ? (
                      <>
                        <label>
                          <span>Jewelry type</span>
                          <select
                            className="input"
                            value={productForm.jewelryType}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                jewelryType: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select jewelry type</option>
                            {JEWELRY_TYPES.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                        </label>
                        <label>
                          <span>Material</span>
                          <input
                            className="input"
                            value={productForm.material}
                            placeholder="e.g. Alloy, Brass"
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                material: e.target.value,
                              }))
                            }
                          />
                        </label>
                        <label>
                          <span>Occasion</span>
                          <select
                            className="input"
                            value={productForm.jewelryOccasion}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                jewelryOccasion: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select occasion</option>
                            {JEWELRY_OCCASIONS.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                        </label>
                        <label>
                          <span>Color / finish</span>
                          <input
                            className="input"
                            value={productForm.finish}
                            placeholder="e.g. Gold plated"
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                finish: e.target.value,
                              }))
                            }
                          />
                        </label>
                      </>
                    ) : null}

                    {productFormProfile === 'decorative' ? (
                      <>
                        <label>
                          <span>Item type</span>
                          <select
                            className="input"
                            value={productForm.decorType}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                decorType: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select item type</option>
                            {DECOR_ITEM_TYPES.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                        </label>
                        <label>
                          <span>Material</span>
                          <select
                            className="input"
                            value={productForm.decorMaterial}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                decorMaterial: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select material</option>
                            {DECOR_MATERIALS.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                </label>
                        <label>
                          <span>Dimensions</span>
                <input
                  className="input"
                            value={productForm.dimensions}
                            placeholder="e.g. 12 x 8 inch"
                  onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                dimensions: e.target.value,
                              }))
                  }
                />
                </label>
                        <label>
                          <span>Color / theme</span>
                <input
                  className="input"
                            value={productForm.theme}
                            placeholder="e.g. Antique gold"
                  onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                theme: e.target.value,
                              }))
                  }
                />
                </label>
                      </>
                    ) : null}

                    {productFormProfile === 'toysGifts' ? (
                      <>
                        <label>
                          <span>Product type</span>
                <select
                  className="input"
                            value={productForm.toyType}
                  onChange={(e) =>
                    setProductForm((prev) => ({
                      ...prev,
                                toyType: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select product type</option>
                            {TOY_GIFT_TYPES.map((item) => (
                              <option key={item} value={item}>
                                {item}
                    </option>
                  ))}
                </select>
                </label>
                        <label>
                          <span>Age group</span>
                          <select
                            className="input"
                            value={productForm.ageGroup}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                ageGroup: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select age group</option>
                            {TOY_AGE_GROUPS.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                        </label>
                        <label>
                          <span>Material</span>
                <input
                  className="input"
                            value={productForm.material}
                            placeholder="e.g. Soft fabric, Plastic"
                  onChange={(e) =>
                    setProductForm((prev) => ({
                      ...prev,
                                material: e.target.value,
                                toyMaterial: e.target.value,
                              }))
                            }
                          />
                        </label>
                        <label>
                          <span>Occasion</span>
                          <select
                            className="input"
                            value={productForm.toyOccasion}
                            onChange={(e) =>
                              setProductForm((prev) => ({
                                ...prev,
                                toyOccasion: e.target.value,
                              }))
                            }
                          >
                            <option value="">Select occasion</option>
                            {TOY_OCCASIONS.map((item) => (
                              <option key={item} value={item}>
                                {item}
                              </option>
                            ))}
                          </select>
                        </label>
                      </>
                    ) : null}
              </div>

                  <label className="shop-field-block">
                    <span>Product photos</span>
                    <input
                      className="input"
                      type="file"
                      accept="image/jpeg,image/png,image/webp,image/jpg"
                      multiple
                      onChange={onProductPhotosSelected}
                    />
                  </label>
                  <p className="muted shop-help">Up to 4 photos · JPG, PNG, or WEBP</p>

                  {(existingProductPhotos.length > 0 ||
                    productPhotoPreviewUrls.length > 0) ? (
                    <div className="shop-photo-row">
                      {existingProductPhotos.map((url, index) => (
                        <div
                          key={`existing-${url}-${index}`}
                          className="shop-photo-thumb"
                        >
                          {/* eslint-disable-next-line @next/next/no-img-element */}
                          <img
                            src={resolveMediaUrl(url)}
                            alt={`Product photo ${index + 1}`}
                          />
                          <button
                            type="button"
                            onClick={() => removeExistingProductPhoto(index)}
                            aria-label="Remove photo"
                          >
                            ×
                          </button>
            </div>
                      ))}
                      {productPhotoPreviewUrls.map((url, index) => (
                        <div
                          key={`new-${url}-${index}`}
                          className="shop-photo-thumb"
                        >
                          {/* eslint-disable-next-line @next/next/no-img-element */}
                          <img
                            src={url}
                            alt={`New product photo ${index + 1}`}
                          />
                          <button
                            type="button"
                            onClick={() => removeNewProductPhoto(index)}
                            aria-label="Remove new photo"
                          >
                            ×
                          </button>
                        </div>
                      ))}
                    </div>
                  ) : null}

                  <label className="shop-field-block">
                    <span>Description</span>
            <textarea
              className="input"
              rows={3}
                      placeholder={productDescriptionHint(productFormProfile)}
              value={productForm.description}
              onChange={(e) =>
                setProductForm((prev) => ({
                  ...prev,
                  description: e.target.value,
                }))
              }
            />
                  </label>

                  <label className="shop-check">
              <input
                type="checkbox"
                checked={productForm.inStock}
                onChange={(e) =>
                  setProductForm((prev) => ({
                    ...prev,
                    inStock: e.target.checked,
                  }))
                }
              />
              In stock
            </label>

                  <div className="shop-actions">
                    <PremiumButton
                      label={editingProductId ? 'Save changes' : 'Add product'}
                      type="submit"
                      compact
                    />
                    {editingProductId ? (
                      <PremiumButton
                        label="Cancel edit"
                        variant="ghost"
                        showArrow={false}
                        compact
                        type="button"
                        onClick={() =>
                          resetProductForm(productForm.categoryId)
                        }
                      />
                    ) : null}
                  </div>
          </form>
              </div>

              <div className="shop-panel shop-panel-table">
                <div className="shop-panel-head">
                  <h3>Products</h3>
                  <p>
                    {catalogProducts.length === 0
                      ? 'No products yet.'
                      : catalogCategoryFilter === 'all'
                        ? `${catalogProducts.length} item${catalogProducts.length === 1 ? '' : 's'} · sorted by category`
                        : `${visibleCatalogProducts.length} of ${catalogProducts.length} item${catalogProducts.length === 1 ? '' : 's'}`}
                  </p>
                </div>

                {catalogProducts.length > 0 ? (
                  <div className="shop-catalog-toolbar">
                    <span className="shop-catalog-label">Category</span>
                    <FilterChips
                      options={catalogCategoryOptions}
                      value={catalogCategoryFilter}
                      onChange={setCatalogCategoryFilter}
                    />
                  </div>
                ) : null}

                {catalogProducts.length === 0 ? (
                  <div className="shop-empty">No products in this shop yet.</div>
                ) : visibleCatalogProducts.length === 0 ? (
                  <div className="shop-empty">No products in this category.</div>
                ) : (
                  <div className="table-wrap">
                    <table className="table table-compact shop-data-table">
                <thead>
                  <tr>
                    <th>Photo</th>
                    <th>Name</th>
                    <th>Category</th>
                    <th>Price</th>
                    <th>Org price</th>
                          <th>Qty / Stock</th>
                    <th>Action</th>
                  </tr>
                </thead>
                <tbody>
                        {visibleCatalogProducts.map((product) => (
                    <tr key={product.id}>
                      <td>
                        {resolveMediaUrl(product.imageUrl) ? (
                          <div className="media-thumb-wrap">
                            {/* eslint-disable-next-line @next/next/no-img-element */}
                            <img
                              src={resolveMediaUrl(product.imageUrl)}
                              alt={product.name}
                              className="media-thumb"
                              onError={(event) => {
                                event.currentTarget.style.display = 'none';
                                const fallback =
                                  event.currentTarget.nextElementSibling;
                                if (fallback) fallback.hidden = false;
                              }}
                            />
                            <span className="media-thumb-fallback" hidden>
                              Missing
                            </span>
                          </div>
                        ) : (
                                <span className="muted" style={{ fontSize: 12 }}>
                                  No photo
                                </span>
                        )}
                      </td>
                            <td>
                              <strong className="shop-product-name">{product.name}</strong>
                              {product.details ? (
                                <div className="muted" style={{ fontSize: 12, marginTop: 2 }}>
                                  {product.details}
                                </div>
                              ) : null}
                              {product.description ? (
                                <div className="muted" style={{ fontSize: 12, marginTop: 2 }}>
                                  {String(product.description).slice(0, 80)}
                                  {String(product.description).length > 80 ? '…' : ''}
                                </div>
                              ) : null}
                            </td>
                      <td>{product.categoryName}</td>
                            <td>
                              <strong>₹{product.price}</strong>
                              {product.minPrice != null || product.maxPrice != null ? (
                                <div className="muted" style={{ fontSize: 12 }}>
                                  ₹{product.minPrice ?? '—'} – ₹{product.maxPrice ?? '—'}
                                </div>
                              ) : null}
                            </td>
                            <td>
                              {product.originalPrice != null ? (
                                <strong>₹{product.originalPrice}</strong>
                              ) : (
                                <span className="muted">—</span>
                              )}
                            </td>
                            <td>
                              <div className="shop-stock-cell">
                                <strong>
                                  {product.stockLeft == null
                                    ? '—'
                                    : `${product.stockLeft} qty`}
                                </strong>
                                <span
                                  className={
                                    product.inStock !== false &&
                                    (product.stockLeft == null ||
                                      Number(product.stockLeft) > 0)
                                      ? 'badge badge-approved'
                                      : 'badge badge-rejected'
                                  }
                                >
                                  {product.inStock !== false &&
                                  (product.stockLeft == null ||
                                    Number(product.stockLeft) > 0)
                                    ? 'In stock'
                                    : 'Out of stock'}
                                </span>
                              </div>
                            </td>
                            <td>
                              <div className="shop-row-actions">
                                <PremiumButton
                                  label="Edit"
                                  variant="ghost"
                                  showArrow={false}
                                  compact
                                  type="button"
                                  onClick={() => startEditProduct(product)}
                                />
                        <PremiumButton
                          label="Delete"
                          variant="danger"
                          showArrow={false}
                          compact
                          type="button"
                          onClick={() => removeProduct(product.id)}
                        />
                              </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
                  </div>
            )}
          </div>
            </div>
          ) : null}

          {activeTab === 'orders' ? (
            <div className="shop-tab shop-tab-orders">
              {home?.billing?.canReceiveNewOrders === false ? (
                <div className="alert-inline alert-error">
                  {home.billing.ordersBlockedReason ||
                    'This vendor cannot receive new orders until subscription is active and approved.'}
                </div>
              ) : null}

              <div className="shop-tab-summary">
                <div className="shop-tab-summary-card is-primary">
                  <span>Orders</span>
                  <strong>{ordersSentList.length}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Open</span>
                  <strong>{ordersActive}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>From cart</span>
                  <strong>{sentCartOrders.length}</strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Cart total</span>
                  <strong>₹{orderPreviewTotal}</strong>
                </div>
              </div>

              <form className="shop-panel" onSubmit={addOrder}>
                <div className="shop-panel-head">
                  <h3>Place order for vendor</h3>
                  <p>
                    {home?.billing?.canReceiveNewOrders === false
                      ? 'Order placement is blocked until the vendor subscribes and you approve payment.'
                      : 'Order appears instantly on the vendor app Orders screen.'}
                  </p>
                </div>

                <div className="shop-form-grid">
                  <label>
                    <span>Customer name</span>
                    <input
                      className="input"
                      placeholder="Optional"
                      value={orderForm.customerName}
                      onChange={(e) =>
                        setOrderForm((prev) => ({
                          ...prev,
                          customerName: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    <span>Delivery fee (₹)</span>
                    <input
                      className="input"
                      type="number"
                      min="0"
                      value={orderForm.deliveryFee}
                      onChange={(e) =>
                        setOrderForm((prev) => ({
                          ...prev,
                          deliveryFee: e.target.value,
                        }))
                      }
                    />
                  </label>
                </div>

                <label className="shop-field-block">
                  <span>Note for vendor</span>
                  <textarea
                    className="input"
                    rows={2}
                    placeholder="Optional priority note"
                    value={orderForm.note}
                    onChange={(e) =>
                      setOrderForm((prev) => ({ ...prev, note: e.target.value }))
                    }
                  />
                </label>

                <div className="shop-order-builder">
                  <div className="shop-panel-head compact">
                    <h3>Add products</h3>
                    <p>Build the cart before sending.</p>
                  </div>
                  <div className="shop-order-add">
                    <select
                      className="input"
                      value={orderLineDraft.productId}
                      onChange={(e) =>
                        setOrderLineDraft((prev) => ({
                          ...prev,
                          productId: e.target.value,
                        }))
                      }
                    >
                      <option value="">Select product</option>
                      {catalogProducts.map((product) => (
                        <option key={product.id} value={product.id}>
                          {product.name} (₹{product.price})
                        </option>
                      ))}
                    </select>
                    <input
                      className="input"
                      type="number"
                      min="1"
                      value={orderLineDraft.quantity}
                      onChange={(e) =>
                        setOrderLineDraft((prev) => ({
                          ...prev,
                          quantity: e.target.value,
                        }))
                      }
                    />
                    <PremiumButton
                      label="Add"
                      variant="ghost"
                      showArrow={false}
                      compact
                      type="button"
                      onClick={addOrderLine}
                    />
                  </div>

                  {orderLines.length > 0 ? (
                    <div className="shop-order-lines">
                      {orderLines.map((line) => (
                        <div key={line.productId} className="shop-order-line">
                          <span>
                            {line.quantity}× {line.name}
                            <em>
                              ₹{Number(line.price) * Number(line.quantity)}
                            </em>
                          </span>
                          <PremiumButton
                            label="Remove"
                            variant="danger"
                            showArrow={false}
                            compact
                            type="button"
                            onClick={() => removeOrderLine(line.productId)}
                          />
                        </div>
                      ))}
                      <div className="shop-order-total">
                        Order total: <strong>₹{orderPreviewTotal}</strong>
                      </div>
                    </div>
                  ) : (
                    <p className="muted shop-empty-note">No products added yet.</p>
                  )}
                </div>

                <div className="shop-actions">
                  <PremiumButton
                    label="Send order to vendor app"
                    type="submit"
                    compact
                    disabled={
                      orderLines.length === 0 ||
                      home?.billing?.canReceiveNewOrders === false
                    }
                  />
                </div>
              </form>

              <div className="shop-panel shop-panel-table">
                <div className="shop-panel-head">
                  <h3>Orders sent to vendor</h3>
                  <p>
                    {ordersSentList.length === 0
                      ? 'No orders yet.'
                      : `${ordersSentList.length} order${ordersSentList.length === 1 ? '' : 's'} · includes cart dispatches + admin-placed`}
                  </p>
                </div>
                {ordersSentList.length === 0 ? (
                  <div className="shop-empty">No orders sent to this vendor yet.</div>
                ) : (
                  <div className="table-wrap">
                    <table className="table table-compact shop-data-table">
                      <thead>
                        <tr>
                          <th>Order</th>
                          <th>Source</th>
                          <th>Items</th>
                          <th>Total</th>
                          <th>Status</th>
                          <th>Reason</th>
                          <th>Created</th>
                          <th>Action</th>
                        </tr>
                      </thead>
                      <tbody>
                        {ordersSentList.map((row) => {
                          if (row.source === 'cart') {
                            return (
                              <tr key={row.key}>
                                <td>
                                  <strong className="shop-product-name">
                                    {row.orderNumber}
                                  </strong>
                                  <div className="muted" style={{ fontSize: 11 }}>
                                    {row.customerName}
                                  </div>
                                </td>
                                <td>
                                  <span className="badge badge-pending">Cart order</span>
                                </td>
                                <td>{row.itemCount}</td>
                                <td>₹{row.amount}</td>
                                <td>
                                  <span className={orderStatusBadgeClass(row.status)}>
                                    {statusText(row.status)}
                                  </span>
                                  {row.sentAt ? (
                                    <div className="muted" style={{ fontSize: 11, marginTop: 4 }}>
                                      sent {new Date(row.sentAt).toLocaleString()}
                                    </div>
                                  ) : null}
                                </td>
                                <td>
                                  <span className="muted" style={{ fontSize: 12 }}>
                                    —
                                  </span>
                                </td>
                                <td>
                                  {row.createdAt
                                    ? new Date(row.createdAt).toLocaleString()
                                    : '—'}
                                </td>
                                <td>
                                  <Link
                                    href={row.href}
                                    className="btn btn-ghost btn-compact"
                                  >
                                    Open cart
                                  </Link>
                                </td>
                              </tr>
                            );
                          }

                          const order = row.raw;
                          const edit = orderEdits[order.id] || {
                            status: order.status,
                            closureReason: order.closureReason || '',
                          };
                          const needsReason = REQUEST_REASON_STATUSES.includes(
                            edit.status
                          );

                          return (
                            <tr key={row.key}>
                              <td>
                                <strong className="shop-product-name">
                                  {order.orderNumber}
                                </strong>
                                <div className="muted" style={{ fontSize: 11 }}>
                                  {row.customerName}
                                </div>
                              </td>
                              <td>
                                <span className="badge badge-approved">Admin placed</span>
                              </td>
                              <td>{row.itemCount}</td>
                              <td>₹{row.amount}</td>
                              <td>
                                <select
                                  className="input shop-status-select"
                                  value={edit.status}
                                  onChange={(e) =>
                                    setOrderEdit(order.id, 'status', e.target.value)
                                  }
                                >
                                  {[
                                    'new',
                                    'preparing',
                                    'ready',
                                    'out_for_delivery',
                                    'delivered',
                                    'cancelled',
                                    'return_requested',
                                    'returned',
                                    'exchange_requested',
                                    'exchanged',
                                  ].map((status) => (
                                    <option key={status} value={status}>
                                      {status}
                                    </option>
                                  ))}
                                </select>
                                <div className="shop-status-current">
                                  <span className={orderStatusBadgeClass(order.status)}>
                                    current: {order.status}
                                  </span>
                                </div>
                              </td>
                              <td>
                                {needsReason || order.closureReason ? (
                                  <textarea
                                    className="input shop-reason-input"
                                    rows={2}
                                    placeholder="Reason (required for cancel/request)"
                                    value={edit.closureReason}
                                    onChange={(e) =>
                                      setOrderEdit(
                                        order.id,
                                        'closureReason',
                                        e.target.value
                                      )
                                    }
                                  />
                                ) : (
                                  <span className="muted" style={{ fontSize: 12 }}>
                                    —
                                  </span>
                                )}
                                {order.closureReason ? (
                                  <div className="muted shop-saved-reason">
                                    saved: {order.closureReason}
                                  </div>
                                ) : null}
                              </td>
                              <td>
                                {order.createdAt
                                  ? new Date(order.createdAt).toLocaleString()
                                  : '—'}
                              </td>
                              <td>
                                <PremiumButton
                                  label="Update"
                                  variant="ghost"
                                  showArrow={false}
                                  compact
                                  type="button"
                                  onClick={() => saveOrderStatus(order)}
                                />
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </div>
          ) : null}

          {activeTab === 'earnings' ? (
            <div className="shop-tab shop-tab-orders">
              <div
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  gap: 12,
                  flexWrap: 'wrap',
                  alignItems: 'center',
                  marginBottom: 12,
                }}
              >
                <FilterChips
                  options={EARNINGS_PERIOD_OPTIONS}
                  value={earningsPeriod}
                  onChange={setEarningsPeriod}
                />
                <Link href="/vendors/earnings" className="btn btn-ghost btn-compact">
                  All shops
                </Link>
              </div>

              <div className="shop-tab-summary">
                <div className="shop-tab-summary-card is-primary">
                  <span>Earnings</span>
                  <strong>
                    {earningsLoading
                      ? '…'
                      : formatOverviewMoney(earningsRow?.earnings)}
                  </strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Orders</span>
                  <strong>
                    {earningsLoading ? '…' : earningsRow?.ordersCount ?? 0}
                  </strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Items sold</span>
                  <strong>
                    {earningsLoading ? '…' : earningsRow?.itemsSold ?? 0}
                  </strong>
                </div>
                <div className="shop-tab-summary-card">
                  <span>Cart / app</span>
                  <strong style={{ fontSize: 16 }}>
                    {earningsLoading
                      ? '…'
                      : `${formatOverviewMoney(earningsRow?.cartEarnings)} / ${formatOverviewMoney(earningsRow?.vendorAppEarnings)}`}
                  </strong>
                </div>
              </div>

              <div className="shop-panel" style={{ marginTop: 12 }}>
                <div className="shop-panel-head compact">
                  <h3>Recent delivered sales</h3>
                  <p>Delivered cart lines and vendor-app orders in this period.</p>
                </div>
                {earningsLoading ? (
                  <div className="shop-empty">Loading earnings…</div>
                ) : !(earningsRow?.recentOrders || []).length ? (
                  <div className="shop-empty">
                    No delivered sales in this period.
                  </div>
                ) : (
                  <div className="table-card">
                    <table className="data-table">
                      <thead>
                        <tr>
                          <th>Order</th>
                          <th>Source</th>
                          <th>Items</th>
                          <th>Amount</th>
                          <th>Delivered</th>
                        </tr>
                      </thead>
                      <tbody>
                        {earningsRow.recentOrders.map((row) => (
                          <tr
                            key={`${row.source}-${row.orderNumber}-${row.deliveredAt}`}
                          >
                            <td>
                              <strong>{row.orderNumber || '—'}</strong>
                            </td>
                            <td>{row.source === 'cart' ? 'Cart' : 'Vendor app'}</td>
                            <td>{row.itemsSold ?? 0}</td>
                            <td>{formatOverviewMoney(row.amount)}</td>
                            <td>{formatOverviewDate(row.deliveredAt)}</td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </div>
            </div>
          ) : null}

          {activeTab === 'profile' ? (
            <div className="shop-tab shop-tab-profile">
              <VendorProfilePanel
                vendorId={vendorId}
                compact
                hideStats
                onUpdated={() => {
                  loadHome();
                  loadProfile();
                }}
              />
            </div>
      ) : null}
    </>
      ) : null}
    </div>
  );
}
