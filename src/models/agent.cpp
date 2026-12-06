#include "agent.h"

Agent::Agent(const QString& employeeId,
             const QString& assignedArea,
             const bool& isActive,
             const QString& firstName,
             const QString& lastName,
             const QString& email,
             const QString& phone,
             const QDateTime& createdAt,
             QObject* parent)
    :User(employeeId,firstName,lastName,email,phone,createdAt)
    ,m_employeeId(employeeId)
    ,m_assignedArea(assignedArea)
    ,m_isActive(isActive)
{
    emit agentProfileCreated();
}

QString Agent::getEmployeeId() const
{
    return m_employeeId;
}


QString Agent::getAssignedArea() const
{
    return m_assignedArea;
}

void Agent::setAssignedArea(const QString &assignedArea)
{
    m_assignedArea = assignedArea;
    emit assignedAreaChanged();
}

bool Agent::getIsActive() const
{
    return m_isActive;
}

void Agent::setIsActive(bool isActive)
{
    m_isActive = isActive;
    emit isActiveChanged();
}
