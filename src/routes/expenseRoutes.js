const express = require('express');
const router = express.Router();
const expenseController = require('../controllers/expenseController');

/**
 * @swagger
 * components:
 *   schemas:
 *     Expense:
 *       type: object
 *       required:
 *         - title
 *         - category
 *         - amount
 *         - dueDate
 *       properties:
 *         id:
 *           type: integer
 *         title:
 *           type: string
 *         category:
 *           type: string
 *           enum: [Gas, Agua, Luz, Boleto, Pix, Remedios, Comida, Gasolina, Academia, Outros]
 *         amount:
 *           type: number
 *         dueDate:
 *           type: string
 *           format: date-time
 *         status:
 *           type: string
 *           enum: [PENDING, PAID]
 */

/**
 * @swagger
 * /expenses:
 *   get:
 *     summary: Retorna todas as contas
 *     tags: [Expenses]
 *     responses:
 *       200:
 *         description: Lista de contas
 */
router.get('/', expenseController.getAll);

/**
 * @swagger
 * /expenses/{id}:
 *   get:
 *     summary: Retorna uma conta pelo ID
 *     tags: [Expenses]
 *     parameters:
 *       - in: path
 *         name: id
 *         schema:
 *           type: integer
 *         required: true
 *     responses:
 *       200:
 *         description: Detalhes da conta
 */
router.get('/:id', expenseController.getById);

/**
 * @swagger
 * /expenses:
 *   post:
 *     summary: Cria uma nova conta
 *     tags: [Expenses]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             $ref: '#/components/schemas/Expense'
 *     responses:
 *       201:
 *         description: Conta criada
 */
router.post('/', expenseController.create);

/**
 * @swagger
 * /expenses/{id}:
 *   put:
 *     summary: Atualiza uma conta
 *     tags: [Expenses]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             $ref: '#/components/schemas/Expense'
 *     responses:
 *       200:
 *         description: Conta atualizada
 */
router.put('/:id', expenseController.update);

/**
 * @swagger
 * /expenses/{id}:
 *   delete:
 *     summary: Remove uma conta
 *     tags: [Expenses]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *     responses:
 *       204:
 *         description: Conta removida
 */
router.delete('/:id', expenseController.delete);

module.exports = router;
