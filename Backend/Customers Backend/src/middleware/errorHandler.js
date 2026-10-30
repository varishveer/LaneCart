const AppError = require('../utils/AppError');

function notFoundHandler(req, res, next) {
  next(new AppError(`Route not found: ${req.method} ${req.originalUrl}`, 404));
}

function shouldLogError(err, statusCode) {
  if (err.isOperational && statusCode < 500) return false;
  if (statusCode < 500) return false;
  return true;
}

function errorHandler(err, req, res, next) {
  let statusCode = err.statusCode || 500;
  let message = err.message || 'Internal server error';
  let details = err.details || null;

  if (err.name === 'ValidationError') {
    statusCode = 400;
    message = 'Validation failed';
    details = Object.values(err.errors || {}).map((e) => e.message);
  }

  if (err.name === 'JsonWebTokenError') {
    statusCode = 401;
    message = 'Invalid token';
  }

  if (err.name === 'TokenExpiredError') {
    statusCode = 401;
    message = 'Token expired';
  }

  if (err.name === 'MulterError') {
    statusCode = 400;
    message = err.message || 'File upload failed';
  }

  if (shouldLogError(err, statusCode)) {
    console.error(
      `[${req.method}] ${req.originalUrl} → ${statusCode}`,
      err.stack || err.message || err
    );
  }

  res.status(statusCode).json({
    success: false,
    message,
    details,
  });
}

module.exports = { notFoundHandler, errorHandler };
