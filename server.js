// NAMAL BOOK STORE - PRODUCTION SERVER WITH SECURE ADMIN AUTHENTICATION
// Node.js HTTP Server with Middleware & Protected Admin APIs

require('dotenv').config();
const http = require('http');
const fs = require('fs');
const path = require('path');
const url = require('url');
const { verifyAdminUser, supabaseServer } = require('./lib/supabase/server');

const PORT = process.env.PORT || 3000;
const PUBLIC_DIR = __dirname;

// MIME Types Mapping
const MIME_TYPES = {
  '.html': 'text/html; charset=UTF-8',
  '.css': 'text/css; charset=UTF-8',
  '.js': 'application/javascript; charset=UTF-8',
  '.json': 'application/json; charset=UTF-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon'
};

// Helper to parse JSON request body
function parseJsonBody(req) {
  return new Promise((resolve, reject) => {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        resolve(body ? JSON.parse(body) : {});
      } catch (e) {
        reject(new Error('Invalid JSON payload'));
      }
    });
    req.on('error', reject);
  });
}

// Helper to send JSON responses
function sendJson(res, statusCode, data) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json',
    'Cache-Control': 'no-store, no-cache, must-revalidate',
    'X-Content-Type-Options': 'nosniff'
  });
  res.end(JSON.stringify(data));
}

// Admin Authentication Middleware for API endpoints
async function adminAuthMiddleware(req, res) {
  const authHeader = req.headers['authorization'];
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    sendJson(res, 401, {
      success: false,
      error: 'Unauthorized: Missing or malformed Authorization header. Expected Bearer token.'
    });
    return null;
  }

  const token = authHeader.substring(7).trim();
  const authResult = await verifyAdminUser(token);

  if (!authResult.authorized) {
    sendJson(res, 403, {
      success: false,
      error: authResult.error || 'Access Denied: Insufficient administrative privileges.'
    });
    return null;
  }

  return authResult; // Contains { user, role }
}

const server = http.createServer(async (req, res) => {
  const parsedUrl = url.parse(req.url, true);
  const pathname = parsedUrl.pathname;

  // Set Security Headers
  res.setHeader('X-Frame-Options', 'SAMEORIGIN');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // PUBLIC CONFIG ENDPOINT (Safe public credentials only)
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  if (req.method === 'GET' && pathname === '/api/config') {
    return sendJson(res, 200, {
      SUPABASE_URL: process.env.SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL || '',
      SUPABASE_ANON_KEY: process.env.SUPABASE_ANON_KEY || process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY || ''
      // NOTE: SUPABASE_SERVICE_ROLE_KEY is intentionally EXCLUDED!
    });
  }

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // PUBLIC HOMEPAGE DATA ENDPOINT (Categories, Products, Banners, Reviews)
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  if (req.method === 'GET' && pathname === '/api/homepage/data') {
      // existing code unchanged
    if (supabaseServer) {
      try {
        const [
          { data: categories },
          { data: products },
          { data: banners },
          { data: reviews },
          { data: settings }
        ] = await Promise.all([
          supabaseServer.from('categories').select('*').eq('is_active', true).order('display_order'),
          supabaseServer.from('products').select('*, product_images(*), categories(name, slug)').eq('published_status', 'published'),
          supabaseServer.from('banners').select('*').eq('is_active', true).order('display_order'),
          supabaseServer.from('reviews').select('*, products(title, slug)').eq('status', 'approved').order('created_at', { ascending: false }).limit(6),
          supabaseServer.from('site_settings').select('*')
        ]);

        return sendJson(res, 200, {
          success: true,
          fromSupabase: true,
          categories: categories || [],
          products: products || [],
          banners: banners || [],
          reviews: reviews || [],
          settings: settings || []
        });
      } catch (err) {
        return sendJson(res, 500, { success: false, error: err.message });
      }
    } else {
      return sendJson(res, 200, {
        success: true,
        fromSupabase: false,
        categories: [],
        products: [],
        banners: [],
        reviews: [],
        settings: []
      });
    }
  }

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // PUBLIC PRODUCT DETAIL API ENDPOINT (/api/product/:slug)
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // (unchanged)
  if (req.method === 'GET' && pathname.startsWith('/api/product/')) {
    const slug = decodeURIComponent(pathname.replace('/api/product/', '').trim());
    if (supabaseServer) {
      try {
        const { data: product, error: prodErr } = await supabaseServer
          .from('products')
          .select('*, product_images(*), categories(name, slug)')
          .eq('slug', slug)
          .eq('published_status', 'published')
          .maybeSingle();

        if (prodErr) {
          return sendJson(res, 500, { success: false, error: prodErr.message });
        }
        if (!product) {
          return sendJson(res, 404, { success: false, error: 'Product not found.' });
        }

        // Fetch approved reviews for this product
        const { data: reviews } = await supabaseServer
          .from('reviews')
          .select('*')
          .eq('product_id', product.id)
          .eq('status', 'approved')
          .order('created_at', { ascending: false });

        // Fetch related products in the same category
        let related = [];
        if (product.category_id) {
          const { data: relData } = await supabaseServer
            .from('products')
            .select('*, product_images(*), categories(name, slug)')
            .eq('category_id', product.category_id)
            .neq('id', product.id)
            .eq('published_status', 'published')
            .limit(4);
          related = relData || [];
        }

        return sendJson(res, 200, {
          success: true,
          fromSupabase: true,
          product,
          reviews: reviews || [],
          related
        });
      } catch (err) {
        return sendJson(res, 500, { success: false, error: err.message });
      }
    } else {
      return sendJson(res, 200, {
        success: true,
        fromSupabase: false,
        message: 'Supabase server credentials not configured. Serving local fallback.'
      });
    }
  }

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  if (req.method === 'POST' && pathname === '/api/reviews') {
    try {
      const { productId, reviewerName, reviewerCity, rating, comment } = await parseJsonBody(req);
      if (!productId || !reviewerName || !rating || !comment) {
        return sendJson(res, 400, { success: false, error: 'Name, rating, and review comment are required.' });
      }

      const numRating = parseInt(rating, 10);
      if (numRating < 1 || numRating > 5) {
        return sendJson(res, 400, { success: false, error: 'Rating must be between 1 and 5.' });
      }

      if (supabaseServer) {
        const { data, error } = await supabaseServer
          .from('reviews')
          .insert([{
            product_id: productId,
            reviewer_name: String(reviewerName).substring(0, 100).trim(),
            reviewer_city: reviewerCity ? String(reviewerCity).substring(0, 80).trim() : null,
            rating: numRating,
            comment: String(comment).substring(0, 1000).trim(),
            is_verified_purchase: false,
            status: 'approved'
          }])
          .select()
          .single();

        if (error) return sendJson(res, 500, { success: false, error: error.message });
        return sendJson(res, 201, { success: true, review: data, message: 'Review submitted successfully.' });
      } else {
        return sendJson(res, 201, {
          success: true,
          message: 'Review recorded successfully (local mode).',
          review: {
            id: 'rev_' + Date.now(),
            product_id: productId,
            reviewer_name: reviewerName,
            reviewer_city: reviewerCity || 'Reader',
            rating: numRating,
            comment,
            created_at: new Date().toISOString()
          }
        });
      }
    } catch (e) {
      return sendJson(res, 400, { success: false, error: e.message });
    }
  }

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // PROTECTED ADMIN API ENDPOINTS
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  if (pathname.startsWith('/api/admin/')) {
    const adminSession = await adminAuthMiddleware(req, res);
    if (!adminSession) return; // Middleware already responded with 401/403

          // 0. Dashboard Overview (Protected Server-Side)
      if (req.method === 'GET' && pathname === '/api/admin/dashboard') {
        // All metrics calculated server‑side to avoid client manipulation
        try {
          // 1️⃣ Orders stats
          const { data: allOrders, error: errOrders } = await supabaseServer.from('orders').select('order_status,total,created_date');
          if (errOrders) throw errOrders;
          const totalOrders = allOrders.length;
          const pendingOrders = allOrders.filter(o => o.order_status === 'pending').length;
          const confirmedOrders = allOrders.filter(o => o.order_status === 'processing').length;
          const shippedOrders = allOrders.filter(o => o.order_status === 'shipped').length;
          const deliveredOrders = allOrders.filter(o => o.order_status === 'delivered').length;
          const cancelledOrders = allOrders.filter(o => o.order_status === 'cancelled').length;
          const revenue = allOrders.filter(o => o.order_status !== 'cancelled').reduce((sum, o) => sum + (o.total || 0), 0);

          // 2️⃣ Products stats
          const { data: allProducts, error: errProducts } = await supabaseServer.from('products').select('id,stock_quantity,created_date');
          if (errProducts) throw errProducts;
          const totalProducts = allProducts.length;
          const lowStockProducts = allProducts.filter(p => (p.stock_quantity ?? 0) <= 5).slice(0, 10);

          // 3️⃣ Recent orders (latest 5)
          const recentOrders = allOrders
            .sort((a, b) => new Date(b.created_date) - new Date(a.created_date))
            .slice(0, 5);

          // 4️⃣ Recent products (latest 5)
          const recentProducts = allProducts
            .sort((a, b) => new Date(b.created_date) - new Date(a.created_date))
            .slice(0, 5);

          return sendJson(res, 200, {
            success: true,
            metrics: {
              totalOrders,
              pendingOrders,
              confirmedOrders,
              shippedOrders,
              deliveredOrders,
              cancelledOrders,
              revenue,
              totalProducts,
              lowStockProducts,
              recentOrders,
              recentProducts
            }
          });
        } catch (e) {
          return sendJson(res, 500, { success: false, error: e.message });
        }
      }

    if (req.method === 'GET' && pathname === '/api/admin/verify') {
      return sendJson(res, 200, {
        success: true,
        message: 'Admin authorization verified',
        user: {
          id: adminSession.user.id,
          email: adminSession.user.email
        },
        role: adminSession.role
      });
    }

    // 2. Fetch Orders (Protected Server-Side)
    if (req.method === 'GET' && pathname === '/api/admin/orders') {
      if (supabaseServer) {
        const { data: orders, error } = await supabaseServer
          .from('orders')
          .select('*, order_items(*)')
          .order('created_date', { ascending: false });

        if (error) {
          return sendJson(res, 500, { success: false, error: error.message });
        }
        return sendJson(res, 200, { success: true, orders });
      } else {
        // Fallback for local testing without Supabase credentials
        return sendJson(res, 200, { 
          success: true, 
          orders: [],
          notice: 'Supabase server credentials not configured. Serving local fallback.' 
        });
      }
    }

    // 3. Update Order Status (Protected Server-Side)
    if (req.method === 'POST' && pathname === '/api/admin/orders/update-status') {
      try {
        const { orderId, newStatus } = await parseJsonBody(req);
        if (!orderId || !newStatus) {
          return sendJson(res, 400, { success: false, error: 'orderId and newStatus are required.' });
        }

        if (supabaseServer) {
          const { data, error } = await supabaseServer
            .from('orders')
            .update({ order_status: newStatus })
            .eq('id', orderId)
            .select();

          if (error) return sendJson(res, 500, { success: false, error: error.message });
          return sendJson(res, 200, { success: true, updated: data });
        } else {
          return sendJson(res, 200, { success: true, message: `Status updated to ${newStatus} (local mode)` });
        }
      } catch (err) {
        return sendJson(res, 400, { success: false, error: err.message });
      }
    }

    // 4. Add Product (Protected Server-Side)
    if (req.method === 'POST' && pathname === '/api/admin/products/create') {
      try {
        const productData = await parseJsonBody(req);
        if (!productData.title || !productData.author || !productData.sale_price) {
          return sendJson(res, 400, { success: false, error: 'Title, Author, and Sale Price are required.' });
        }

        if (supabaseServer) {
          const { data, error } = await supabaseServer
            .from('products')
            .insert([productData])
            .select()
            .single();

          if (error) return sendJson(res, 500, { success: false, error: error.message });
          return sendJson(res, 201, { success: true, product: data });
        } else {
          return sendJson(res, 201, { success: true, product: productData });
        }
      } catch (err) {
        return sendJson(res, 400, { success: false, error: err.message });
      }
    }

    // Unknown admin API route
    return sendJson(res, 404, { success: false, error: 'Admin API endpoint not found.' });
  }

  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // STATIC FILE SERVING WITH ROUTE PROTECTION
  // =========================================================================
// CHECKOUT ENDPOINT
// =========================================================================
if (req.method === 'POST' && pathname === '/api/checkout') {
  try {
    const payload = await parseJsonBody(req);
    const { full_name, mobile, address, city, province, payment_method, items } = payload;
    if (!full_name || !mobile || !address || !city || !province || !payment_method || !Array.isArray(items) || items.length === 0) {
      return sendJson(res, 400, { success: false, error: 'Missing required fields or cart items.' });
    }
    // Validate products and stock
    const productIds = items.map(i => i.product_id);
    const { data: products, error: prodErr } = await supabaseServer.from('products')
      .select('id, sale_price, original_price, stock_quantity, title, slug')
      .in('id', productIds);
    if (prodErr) return sendJson(res, 500, { success: false, error: prodErr.message });
    const prodMap = {};
    products.forEach(p => { prodMap[p.id] = p; });
    let subtotal = 0;
    const orderItems = [];
    for (const it of items) {
      const prod = prodMap[it.product_id];
      if (!prod) return sendJson(res, 400, { success: false, error: `Product ${it.product_id} not found.` });
      const qty = Number(it.quantity);
      if (isNaN(qty) || qty < 1) return sendJson(res, 400, { success: false, error: `Invalid quantity for ${prod.title}.` });
      if (qty > (prod.stock_quantity ?? 0)) return sendJson(res, 400, { success: false, error: `Insufficient stock for ${prod.title}.` });
      const price = prod.sale_price ?? prod.original_price ?? 0;
      subtotal += price * qty;
      orderItems.push({
        product_id: prod.id,
        book_title_snapshot: prod.title,
        price_snapshot: price,
        quantity: qty,
        subtotal: price * qty
      });
    }
    // Shipping calculation (city/province rules)
    let shipping = 0;
    if (supabaseServer) {
      const { data: shipRules } = await supabaseServer.from('shipping_rules')
        .select('charge')
        .or(`city.eq.${city},province.eq.${province}`)
        .limit(1);
      if (shipRules && shipRules.length) shipping = shipRules[0].charge;
    }
    const discount = 0; // placeholder for coupons
    const total = subtotal - discount + shipping;
    const order_number = 'ORD-' + Date.now() + '-' + Math.random().toString(36).substr(2,4).toUpperCase();

    const orderPayload = {
      order_number,
      customer_name: full_name,
      phone: mobile,
      email: null,
      full_address: address,
      city,
      province,
      payment_method,
      payment_status: payment_method === 'cod' ? 'pending' : 'pending',
      order_status: 'pending',
      subtotal,
      discount,
      shipping_charges: shipping,
      total,
      tracking_information: null,
      notes: null
    };
    const { data: orderInsert, error: orderErr } = await supabaseServer.from('orders').insert(orderPayload).single();
    if (orderErr) return sendJson(res, 500, { success: false, error: orderErr.message });
    // Insert order items
    const itemsToInsert = orderItems.map(i => ({
      order_id: orderInsert.id,
      product_id: i.product_id,
      book_title_snapshot: i.book_title_snapshot,
      price_snapshot: i.price_snapshot,
      quantity: i.quantity,
      subtotal: i.subtotal
    }));
    const { error: itemsErr } = await supabaseServer.from('order_items').insert(itemsToInsert);
    if (itemsErr) {
      await supabaseServer.from('orders').delete().eq('id', orderInsert.id);
      return sendJson(res, 500, { success: false, error: itemsErr.message });
    }
    return sendJson(res, 200, { success: true, order_number });
  } catch (e) {
    return sendJson(res, 500, { success: false, error: e.message });
  }
}
// PUBLIC CUSTOMER REVIEWS SUBMISSION ENDPOINT (POST /api/reviews)
// =========================================================================
  // Clean SEO Product URLs (/book/:slug -> serves product-detail.html)
  if (pathname.startsWith('/book/')) {
    const productDetailPage = path.join(PUBLIC_DIR, 'product-detail.html');
    res.writeHead(200, { 'Content-Type': 'text/html; charset=UTF-8' });
    return fs.createReadStream(productDetailPage).pipe(res);
  }

  let safePath = path.normalize(pathname).replace(/^(\.\.[\/\\])+/, '');
  if (safePath === '/' || safePath === '\\') {
    safePath = '/index.html';
  }

  const filePath = path.join(PUBLIC_DIR, safePath);

  fs.stat(filePath, (err, stats) => {
    if (err || !stats.isFile()) {
      // 404 Not Found
      res.writeHead(404, { 'Content-Type': 'text/html; charset=UTF-8' });
      return res.end(`
        <!DOCTYPE html>
        <html>
        <head><title>Page Not Found - NAMAL BOOK STORE</title><link rel="stylesheet" href="/css/style.css"></head>
        <body class="bg-[#F7F3EA] text-[#2D2118] min-h-screen flex items-center justify-center p-4">
          <div class="text-center">
            <h1 class="text-5xl font-editorial font-bold mb-2">404</h1>
            <p class="text-xs text-[#706357] mb-6">The page you are looking for does not exist.</p>
            <a href="/" class="btn btn-primary">Return to Bookstore</a>
          </div>
        </body>
        </html>
      `);
    }

    const ext = path.extname(filePath).toLowerCase();
    const contentType = MIME_TYPES[ext] || 'application/octet-stream';

    res.writeHead(200, { 'Content-Type': contentType });
    const stream = fs.createReadStream(filePath);
    stream.pipe(res);
  });
});

server.listen(PORT, () => {
  console.log(`====================================================`);
  console.log(` NAMAL BOOK STORE SERVER RUNNING ON PORT ${PORT}`);
  console.log(` URL: http://localhost:${PORT}`);
  console.log(` Admin Portal: http://localhost:${PORT}/admin-login.html`);
  console.log(`====================================================`);
});
