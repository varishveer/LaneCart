const express = require('express');
const {
  getMarketplaceProducts,
  getMarketplaceShops,
} = require('../controllers/marketplace.controller');
const {
  createCustomerEnquiry,
} = require('../controllers/enquiry.controller');

const router = express.Router();

router.get('/products', getMarketplaceProducts);
router.get('/shops', getMarketplaceShops);
router.post('/enquiries', createCustomerEnquiry);

module.exports = router;
