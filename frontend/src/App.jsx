import React from 'react';
import { ConfigProvider } from 'antd';
import zhCN from 'antd/locale/zh_CN';
import ConversationPool from './pages/ConversationPool';
import './App.css';

function App() {
  return (
    <ConfigProvider locale={zhCN}>
      <div className="app-container">
        <ConversationPool />
      </div>
    </ConfigProvider>
  );
}

export default App;
