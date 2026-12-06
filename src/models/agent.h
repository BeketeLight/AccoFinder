#ifndef AGENT_H
#define AGENT_H

#include <QDateTime>
#include "user.h"

class Agent : public User
{
    Q_OBJECT
public:
    Agent(const QString& employeeId,
          const QString& assignedArea,
          const bool& isActive,
          const QString& firstName,
          const QString& lastName,
          const QString& email,
          const QString& phone,
          const QDateTime& createdAt,
          QObject* parent = nullptr);

    QString getEmployeeId() const;

    QString getAssignedArea() const;
    void setAssignedArea(const QString &assignedArea);

    bool getIsActive() const;
    void setIsActive(bool isActive);

signals:
    void agentProfileCreated();
    void assignedAreaChanged();
    void isActiveChanged();

private:
    QString m_employeeId;
    QString m_assignedArea;
    bool m_isActive;
};

#endif // AGENT_H
