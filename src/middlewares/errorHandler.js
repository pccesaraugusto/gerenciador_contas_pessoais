const errorHandler = (err, req, res, next) => {
  console.error(err.stack);

  if (err.name === 'ValidationError') {
    return res.status(400).json({
      status: 'error',
      message: 'Dados inválidos',
      details: err.details
    });
  }

  res.status(500).json({
    status: 'error',
    message: 'Erro interno do servidor'
  });
};

module.exports = errorHandler;
