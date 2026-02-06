#!/bin/bash

echo "Iniciando a criação do projeto Gerenciador de Contas..."

# 1. Criar estrutura de pastas
mkdir -p src/config
mkdir -p src/controllers
mkdir -p src/middlewares
mkdir -p src/routes
mkdir -p src/services
mkdir -p prisma
mkdir -p tests

# 2. Criar package.json
cat << 'EOF' > package.json
{
  "name": "gerenciador-contas-api",
  "version": "1.0.0",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js",
    "test": "jest --detectOpenHandles",
    "prisma:migrate": "npx prisma migrate dev --name init"
  },
  "dependencies": {
    "@prisma/client": "^5.0.0",
    "cors": "^2.8.5",
    "dotenv": "^16.0.0",
    "express": "^4.18.0",
    "express-rate-limit": "^6.0.0",
    "helmet": "^7.0.0",
    "joi": "^17.0.0",
    "swagger-jsdoc": "^6.0.0",
    "swagger-ui-express": "^5.0.0"
  },
  "devDependencies": {
    "jest": "^29.0.0",
    "nodemon": "^3.0.0",
    "prisma": "^5.0.0",
    "supertest": "^6.0.0"
  }
}
EOF

# 3. Criar .env
cat << 'EOF' > .env
DATABASE_URL="file:./dev.db"
PORT=3000
EOF

# 4. Criar .gitignore
cat << 'EOF' > .gitignore
node_modules/
.env
*.log
coverage/
dev.db
dev.db-journal
EOF

# 5. Criar Prisma Schema
cat << 'EOF' > prisma/schema.prisma
generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "sqlite"
  url      = env("DATABASE_URL")
}

model Expense {
  id            Int      @id @default(autoincrement())
  title         String
  category      String
  amount        Float
  dueDate       DateTime
  status        String
  paymentMethod String?
  description   String?
  createdAt     DateTime @default(now())
  updatedAt     DateTime @updatedAt
}
EOF

# 6. Criar Configuração do Swagger
cat << 'EOF' > src/config/swagger.js
const swaggerJsdoc = require('swagger-jsdoc');

const options = {
  definition: {
    openapi: '3.0.0',
    info: {
      title: 'API Controle Financeiro Pessoal',
      version: '1.0.0',
      description: 'API para gerenciamento de contas (Gás, Luz, Mercado, etc)',
    },
    servers: [
      {
        url: 'http://localhost:3000/api',
      },
    ],
  },
  apis: ['./src/routes/*.js'],
};

const specs = swaggerJsdoc(options);
module.exports = specs;
EOF

# 7. Criar Middlewares
cat << 'EOF' > src/middlewares/rateLimiter.js
const rateLimit = require('express-rate-limit');

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100,
  message: { error: 'Muitas requisições deste IP, tente novamente mais tarde.' }
});

module.exports = limiter;
EOF

cat << 'EOF' > src/middlewares/errorHandler.js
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
EOF

# 8. Criar Service
cat << 'EOF' > src/services/expenseService.js
const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

class ExpenseService {
  async create(data) {
    return await prisma.expense.create({ data });
  }

  async findAll() {
    return await prisma.expense.findMany({
      orderBy: { dueDate: 'asc' }
    });
  }

  async findById(id) {
    return await prisma.expense.findUnique({
      where: { id: Number(id) }
    });
  }

  async update(id, data) {
    return await prisma.expense.update({
      where: { id: Number(id) },
      data
    });
  }

  async delete(id) {
    return await prisma.expense.delete({
      where: { id: Number(id) }
    });
  }
}

module.exports = new ExpenseService();
EOF

# 9. Criar Controller
cat << 'EOF' > src/controllers/expenseController.js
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
EOF

# 10. Criar Rotas
cat << 'EOF' > src/routes/expenseRoutes.js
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
EOF

# 11. Criar App.js
cat << 'EOF' > src/app.js
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const swaggerUi = require('swagger-ui-express');
const swaggerSpecs = require('./config/swagger');
const expenseRoutes = require('./routes/expenseRoutes');
const errorHandler = require('./middlewares/errorHandler');
const rateLimiter = require('./middlewares/rateLimiter');

const app = express();

app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(rateLimiter);

app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(swaggerSpecs));
app.get('/swagger', (req, res) => res.redirect('/api/docs'));

app.use('/api/expenses', expenseRoutes);

app.use(errorHandler);

module.exports = app;
EOF

# 12. Criar Server.js
cat << 'EOF' > server.js
require('dotenv').config();
const app = require('./src/app');

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  console.log(`Servidor rodando na porta ${PORT}`);
  console.log(`Documentação disponível em http://localhost:${PORT}/api/docs`);
});
EOF

# 13. Criar Testes
cat << 'EOF' > tests/expense.test.js
const request = require('supertest');
const app = require('../src/app');
const { PrismaClient } = require('@prisma/client');

const prisma = new PrismaClient();

beforeAll(async () => {
  await prisma.expense.deleteMany();
});

afterAll(async () => {
  await prisma.$disconnect();
});

describe('Expense API Endpoints', () => {
  let createdId;

  it('POST /api/expenses - Deve criar uma nova conta', async () => {
    const res = await request(app)
      .post('/api/expenses')
      .send({
        title: 'Conta de Luz',
        category: 'Luz',
        amount: 150.50,
        dueDate: new Date().toISOString(),
        status: 'PENDING'
      });
    
    expect(res.statusCode).toEqual(201);
    expect(res.body).toHaveProperty('id');
    createdId = res.body.id;
  });

  it('GET /api/expenses - Deve listar contas', async () => {
    const res = await request(app).get('/api/expenses');
    expect(res.statusCode).toEqual(200);
    expect(Array.isArray(res.body)).toBeTruthy();
  });

  it('GET /api/expenses/:id - Deve buscar conta por ID', async () => {
    const res = await request(app).get(`/api/expenses/${createdId}`);
    expect(res.statusCode).toEqual(200);
    expect(res.body.id).toEqual(createdId);
  });

  it('PUT /api/expenses/:id - Deve atualizar conta', async () => {
    const res = await request(app)
      .put(`/api/expenses/${createdId}`)
      .send({
        status: 'PAID'
      });
    
    expect(res.statusCode).toEqual(200);
    expect(res.body.status).toEqual('PAID');
  });

  it('DELETE /api/expenses/:id - Deve deletar conta', async () => {
    const res = await request(app).delete(`/api/expenses/${createdId}`);
    expect(res.statusCode).toEqual(204);
  });
});
EOF

echo "Arquivos criados com sucesso!"
echo "Agora execute:"
echo "1. npm install"
echo "2. npx prisma migrate dev --name init"
echo "3. npm start"

