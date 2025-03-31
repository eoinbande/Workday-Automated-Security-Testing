-- DropForeignKey
ALTER TABLE "security_test_results" DROP CONSTRAINT "security_test_results_projectId_fkey";

-- AlterTable
ALTER TABLE "security_test_results" ALTER COLUMN "projectId" DROP NOT NULL;

-- AddForeignKey
ALTER TABLE "security_test_results" ADD CONSTRAINT "security_test_results_projectId_fkey" FOREIGN KEY ("projectId") REFERENCES "Project"("id") ON DELETE SET NULL ON UPDATE CASCADE;
