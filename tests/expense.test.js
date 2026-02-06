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
