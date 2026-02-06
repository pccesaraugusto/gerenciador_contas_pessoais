const expenseService = require('../services/expenseService');
const Joi = require('joi');

const expenseSchema = Joi.object({
  title: Joi.string().required(),
  category: Joi.string().valid('Gas', 'Agua', 'Luz', 'Boleto', 'Pix', 'Remedios', 'Comida', 'Gasolina', 'Academia', 'Outros').required(),
  amount: Joi.number().positive().required(),
  dueDate: Joi.date().iso().required(),
  status: Joi.string().valid('PENDING', 'PAID').default('PENDING'),
  paymentMethod: Joi.string().optional(),
  description: Joi.string().optional()
});

class ExpenseController {
  async create(req, res, next) {
    try {
      const value = await expenseSchema.validateAsync(req.body);
      const expense = await expenseService.create(value);
      res.status(201).json(expense);
    } catch (error) {
      next(error);
    }
  }

  async getAll(req, res, next) {
    try {
      const expenses = await expenseService.findAll();
      res.json(expenses);
    } catch (error) {
      next(error);
    }
  }

  async getById(req, res, next) {
    try {
      const expense = await expenseService.findById(req.params.id);
      if (!expense) return res.status(404).json({ message: 'Conta não encontrada' });
      res.json(expense);
    } catch (error) {
      next(error);
    }
  }

  async update(req, res, next) {
    try {
      const schema = expenseSchema.fork(Object.keys(expenseSchema.describe().keys), (schema) => schema.optional());
      const value = await schema.validateAsync(req.body);
      
      const expense = await expenseService.update(req.params.id, value);
      res.json(expense);
    } catch (error) {
      if (error.code === 'P2025') return res.status(404).json({ message: 'Conta não encontrada' });
      next(error);
    }
  }

  async delete(req, res, next) {
    try {
      await expenseService.delete(req.params.id);
      res.status(204).send();
    } catch (error) {
      if (error.code === 'P2025') return res.status(404).json({ message: 'Conta não encontrada' });
      next(error);
    }
  }
}

module.exports = new ExpenseController();
