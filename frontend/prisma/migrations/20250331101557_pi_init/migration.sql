/*
  Warnings:

  - You are about to drop the column `project_id` on the `security_test_results` table. All the data in the column will be lost.
  - Added the required column `projectId` to the `security_test_results` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "security_test_results" DROP COLUMN "project_id",
ADD COLUMN     "projectId" INTEGER NOT NULL;

-- AddForeignKey
ALTER TABLE "security_test_results" ADD CONSTRAINT "security_test_results_projectId_fkey" FOREIGN KEY ("projectId") REFERENCES "Project"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
