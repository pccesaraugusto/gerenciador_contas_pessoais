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
